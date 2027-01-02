import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/content.dart';
import '../data/day_cycle.dart';
import '../data/fasting.dart';
import '../data/models.dart';
import '../data/quran.dart';
import '../services/calc_method.dart';
import '../services/location.dart';
import '../services/notifications.dart';
import '../services/times.dart';
import 'prefs.dart';
import 'subha.dart';
import 'tasks.dart';

/// تقدّم ورد واحد في يوم واحد.
class SecProgress {
  final Map<String, int> counts;
  bool done;

  /// أبعد موضع بلغته القراءة من نص الورد، من صفر إلى واحد.
  double read;
  SecProgress({Map<String, int>? counts, this.done = false, this.read = 0})
    : counts = counts ?? {};

  Map<String, dynamic> toJson() => {'c': counts, 'done': done, 'r': read};
  factory SecProgress.fromJson(Map j) => SecProgress(
    counts: (j['c'] as Map?)?.map(
      (k, v) => MapEntry(k as String, (v as num).toInt()),
    ),
    done: j['done'] == true,
    read: (j['r'] as num?)?.toDouble() ?? 0,
  );
}

class AppState extends ChangeNotifier {
  late SharedPreferences _sp;
  late AwradBook book;
  Prefs prefs = Prefs();
  late TimesService times;
  SubhaState subha = SubhaState();
  TaskList tasks = TaskList();
  TaskFilter taskFilter = TaskFilter.today;
  Content content = const Content();
  List<Wasiyya> _baseWasaya = const [];

  /// نص «عن أُنْس» (مقدمة الشيخ) من assets/data/about.json.
  String aboutBody = '', aboutSheikh = '';
  QuranIndex quranIndex = const QuranIndex();
  QuranStore quran = QuranStore();

  /// المرفقة مع التطبيق، ثم ما نُشر بعدها دون أن يحلّ محلّها.
  List<Wasiyya> get wasaya {
    final ids = {for (final w in _baseWasaya) w.id};
    return [
      ..._baseWasaya,
      ...content.wasaya.where((w) => !ids.contains(w.id)),
    ];
  }

  /// آخر ورد فُتح، لزر «تابع من حيث توقفت».
  String? lastRead;
  Set<String> favorites = {}, saved = {}, mediaFavorites = {};

  /// day -> sectionId -> progress (يُحتفظ بآخر [historyDays] يومًا)
  Map<String, Map<String, SecProgress>> _progress = {};

  bool ready = false;

  Future<void> init() async {
    _sp = await SharedPreferences.getInstance();
    prefs = Prefs.decode(_sp.getString('prefs'));
    times = TimesService(prefs);
    final raw = await rootBundle.loadString('assets/data/awrad.min.json');
    book = AwradBook.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    CycleWird.doneEarlier = _doneEarlierThisWeek;
    fastingAdjust = prefs.hijriAdjust;
    try {
      final p = jsonDecode(_sp.getString('progress') ?? '{}') as Map;
      final byId = {for (final s in book.sections) s.id: s};
      SecProgress load(String key, Map j) {
        final r = SecProgress.fromJson(j);
        // سجل من نسخة سابقة (بلا «r»): كان الورد يكتمل بتمام عدّاداته، فيبقى كذلك.
        final s = byId[key.split('/').last];
        if (!j.containsKey('r') && s != null && _allCounted(s, r)) {
          r.done = true;
        }
        return r;
      }

      _progress = p.map(
        (day, m) => MapEntry(
          day as String,
          (m as Map).map(
            (k, v) => MapEntry(k as String, load(k, v as Map)),
          ),
        ),
      );
      // انتقلت محاسبة النفس من ختام الصباح إلى ختام الضحى، فينتقل سجلها معها.
      for (final m in _progress.values) {
        final old = m.remove('x/sabah/محاسبة النفس');
        if (old != null) m.putIfAbsent('x/duha/محاسبة النفس', () => old);
      }
    } catch (_) {
      _progress = {};
    }
    try {
      subha = SubhaState.fromJson(
        jsonDecode(_sp.getString('subha') ?? '{}') as Map,
      );
    } catch (_) {}
    try {
      tasks = TaskList.fromJson(jsonDecode(_sp.getString('tasks') ?? '[]'));
      taskFilter = TaskFilter.values.firstWhere(
        (f) => f.name == _sp.getString('tasksFilter'),
        orElse: () => TaskFilter.today,
      );
    } catch (_) {}
    lastRead = _sp.getString('lastRead');
    favorites = {...?_sp.getStringList('favorites')};
    saved = {...?_sp.getStringList('saved')};
    mediaFavorites = {...?_sp.getStringList('mediaFavorites')};
    content = await ContentStore.local(_sp);
    _baseWasaya = Wasiyya.parseList(
      await rootBundle.loadString('assets/data/wasaya.json'),
    );
    final ab = jsonDecode(
      await rootBundle.loadString('assets/data/about.json'),
    ) as Map<String, dynamic>;
    aboutBody = ab['body'] as String? ?? '';
    aboutSheikh = ab['sheikh'] as String? ?? '';
    quranIndex = QuranIndex.parse(
      await rootBundle.loadString('assets/data/surahs.json'),
    );
    ready = true;
    notifyListeners();
    rescheduleReminders();
  }

  // ---------------- prefs ----------------
  void updatePrefs(void Function(Prefs p) f, {bool reschedule = false}) {
    f(prefs);
    fastingAdjust = prefs.hijriAdjust;
    _sp.setString('prefs', prefs.encode());
    notifyListeners();
    if (reschedule) rescheduleReminders();
  }

  // ---------------- الموقع ----------------
  /// يحدّد الموقع من إذن الموقع ويحفظه. [ask]: اطلب الإذن إن لم يُمنح.
  Future<Located> locate({bool ask = true}) async {
    final r = await LocationService.locate(ask: ask);
    if (r.status == LocateStatus.ok) {
      updatePrefs((p) {
        // إن تعذّرت معرفة البلد (بلا إنترنت) أبقينا السابق ما لم يبتعد المستخدم.
        final old = countryOf(p);
        final near = LocationService.distanceKm(p.lat, p.lng, r.lat, r.lng);
        final keep = r.country.isEmpty && p.locationSet && near < 100;
        p.country = keep ? old.code : r.country;
        p.countryName = keep ? old.name : r.countryName;
        p.cityId = 'gps';
        p.lat = r.lat;
        p.lng = r.lng;
        p.placeName = r.name;
        p.locationSet = true;
      }, reschedule: true);
    }
    return r;
  }

  /// عند كل تشغيل: إن كان الموقع من الجهاز فحدّثه بصمت إن انتقل المستخدم (أكثر من ٥ كم).
  Future<void> refreshGpsSilently() async {
    if (prefs.cityId != 'gps') return;
    final r = await LocationService.locate(ask: false);
    if (r.status != LocateStatus.ok) return;
    if (LocationService.distanceKm(prefs.lat, prefs.lng, r.lat, r.lng) < 5 &&
        prefs.placeName != 'موقعي الحالي' &&
        prefs.country.isNotEmpty) {
      return;
    }
    await locate(ask: false);
  }

  /// الجدولة واحدة بعد أخرى، فلا تُبقي جدولة قديمة تنبيهًا ألغته التي بعدها.
  Future<void> _scheduling = Future.value();
  Future<void> rescheduleReminders() => _scheduling = _scheduling.then((_) async {
    try {
      await Notifications.instance.reschedule(this);
    } catch (e) {
      debugPrint('reschedule failed: $e');
    }
  });

  String num(Object n) {
    final s = '$n';
    if (!prefs.arabicDigits) return s;
    const d = '٠١٢٣٤٥٦٧٨٩';
    return s.replaceAllMapped(RegExp(r'\d'), (m) => d[int.parse(m[0]!)]);
  }

  String fmtTime(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final mm = t.minute.toString().padLeft(2, '0');
    return num('$h:$mm ${t.hour < 12 ? 'ص' : 'م'}');
  }

  // ---------------- progress ----------------
  String dayKey([DateTime? d]) {
    final x = d ?? DateTime.now();
    return '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
  }

  /// أقدم يوم محفوظ له قراءة أو تسبيح.
  String? get firstUsedDay {
    final l = [..._progress.keys, ...subha.log.keys]..sort();
    return l.isEmpty ? null : l.first;
  }

  SecProgress progressOf(Section s, [String? day]) {
    final m = _progress.putIfAbsent(day ?? dayKey(), () => {});
    return m.putIfAbsent(s.progressKey, () => SecProgress());
  }

  /// قسم مكرر فُتح من خارج «أوراد اليوم»: يُقاس بأي قراءة من قراءاته.
  Iterable<Section> _readings(Section s) =>
      s.scope == null && repeatedIds.contains(s.id)
      ? [for (final g in groupsOf(s.id)) s.inGroup(g.key)]
      : [s];

  /// يحدد لقسم مكرر المجموعة التي تُحسب لها قراءته الآن.
  Section scoped(Section s, [DateTime? now]) {
    if (s.scope != null || !repeatedIds.contains(s.id)) return s;
    final t = now ?? DateTime.now();
    return s.inGroup(scopeFor(s.id, times.forDay(t), t));
  }

  int countOf(Section s, String key) => progressOf(s).counts[key] ?? 0;

  void setCount(Section s, String key, int v, {bool save = true}) {
    progressOf(s).counts[key] = v;
    if (save) _saveProgress();
    notifyListeners();
  }

  void resetCount(Section s, String key) {
    final p = progressOf(s);
    p.counts.remove(key);
    p.done = false;
    _saveProgress();
    notifyListeners();
  }

  void markDone(Section s) {
    progressOf(s).done = true;
    _saveProgress();
    notifyListeners();
  }

  void resetToday() {
    _progress.remove(dayKey());
    _saveProgress();
    notifyListeners();
  }

  /// يحفظ أبعد موضع بلغته القراءة؛ الرجوع إلى أعلى لا يُنقصه.
  void setRead(Section s, double v) {
    final p = progressOf(s);
    if (v - p.read < .002) return;
    p.read = math.min(v, 1);
    _saveProgress();
    notifyListeners();
  }

  static bool _allCounted(Section s, SecProgress p) =>
      s.counters.isNotEmpty &&
      s.counters.every((c) => (p.counts[c.key] ?? 0) >= c.target);

  /// يكتمل الورد بزر «أتممتُ»، أو بتمام العدّ إن كان آخره ذكرًا معدودًا.
  /// فإن بقي نص بعد آخر عدّاد لم يكتمل بالعدّ وحده.
  static bool _complete(Section s, SecProgress p) =>
      p.done || (s.endsWithCounter && _allCounted(s, p));

  bool isDone(Section s) {
    if (s.scope == null && repeatedIds.contains(s.id)) {
      return _readings(s).any(isDone);
    }
    return _complete(s, progressOf(s));
  }

  double pct(Section s) => pctOn(s, dayKey());

  /// نسبة ورد في يوم بعينه، دون إنشاء سجل لذلك اليوم.
  double pctOn(Section s, String day) {
    if (s.scope == null && repeatedIds.contains(s.id)) {
      return _readings(s).map((r) => pctOn(r, day)).reduce(math.max);
    }
    final p = _progress[day]?[s.progressKey];
    if (p == null) return 0;
    if (_complete(s, p)) return 1;
    return _readPct(s, p);
  }

  /// ما قُرئ من نص الورد بعدد حروفه: النص بموضع القراءة، والمعدود بقدر ما عُدّ منه.
  /// لا تبلغ المئة قبل الإتمام.
  static double _readPct(Section s, SecProgress p) {
    if (s.readLength == 0) return 0;
    var at = p.read * s.readLength;
    // من عدّ ذكرًا فقد قرأ ما قبله، ولو كان ظاهرًا على الشاشة.
    for (final u in s.units) {
      if (u.target > 0 && (p.counts[u.key] ?? 0) > 0) {
        at = math.max(at, u.start.toDouble());
      }
    }
    var sum = 0.0;
    for (final u in s.units) {
      sum += u.target > 0
          ? u.size * math.min((p.counts[u.key] ?? 0) / u.target, 1)
          : (at - u.start).clamp(0, u.size);
    }
    return math.min(sum / s.readLength, .99);
  }

  /// بنود مجموعة: كم اكتمل منها.
  ({int done, int total}) groupStat(CycleWird w) {
    final l = [
      for (final e in w.entriesOn())
        if (!e.extra) e,
    ];
    return (done: l.where((e) => entryDone(w, e)).length, total: l.length);
  }

  /// ورد أسبوعي أُدّي في يوم سابق من أسبوعه (من بدايته حتى أمس).
  bool _doneEarlierThisWeek(CycleEntry e, DateTime day) {
    final w = e.when;
    if (w == null || !w.untilDone) return false;
    final from = w.weekStartOf(day),
        today = DateTime(day.year, day.month, day.day);
    for (
      var d = from;
      d.isBefore(today);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      final k = dayKey(d);
      final secs = [
        for (final id in e.ids) ...book.sections.where((s) => s.id == id),
      ];
      if (secs.isNotEmpty && secs.every((s) => pctOn(s, k) >= 1)) return true;
    }
    return false;
  }

  /// هل اكتمل بند من بنود مجموعة اليوم.
  /// والبند اليدوي في يوم [day] (اليوم إن لم يُحدد).
  bool entryDone(CycleWird w, CycleEntry e, [DateTime? day]) {
    if (!e.manual) return w.entrySections(book, e).every(isDone);
    final (d, k) = _manualKey(w, e, day);
    return _progress[d]?[k]?.done ?? false;
  }

  /// يوم حفظ علامة البند اليدوي ومفتاحها. سورة الكهف ليلة الجمعة ويومها
  /// قراءة واحدة، فتُحفظ بتاريخ الخميس.
  (String, String) _manualKey(CycleWird w, CycleEntry e, DateTime? day) {
    if (e.surah == null) return (dayKey(day), 'x/${w.key}/${e.key}');
    final d = day ?? DateTime.now();
    final thu = DateTime(
      d.year,
      d.month,
      d.day - (d.weekday == DateTime.friday ? 1 : 0),
    );
    return (dayKey(thu), 'x/surah/${e.surah}');
  }

  /// يضع علامة الإنجاز على بند بلا نص (محاسبة النفس، المولد) أو يرفعها.
  void toggleEntry(CycleWird w, CycleEntry e, [DateTime? day]) {
    final (d, k) = _manualKey(w, e, day);
    final m = _progress.putIfAbsent(d, () => {});
    final p = m.putIfAbsent(k, () => SecProgress());
    p.done = !p.done;
    _saveProgress();
    notifyListeners();
  }

  /// جواب التذكير بصيام [day]: نواه، أو ليس هذه المرة، أو null إن لم يُجب.
  /// يُحفظ جواب يوم واحد؛ أما الصيام نفسه فعلامته في «أوراد اليوم».
  bool? fastIntent(DateTime day) {
    final v = _sp.getString('fastIntent')?.split(':');
    return v?.first == dayKey(day) ? v!.last == 'yes' : null;
  }

  void setFastIntent(DateTime day, bool yes) {
    _sp.setString('fastIntent', '${dayKey(day)}:${yes ? 'yes' : 'no'}');
    notifyListeners();
    rescheduleReminders();
  }

  /// نسبة إتمام ورد من أوراد اليوم والليلة في يوم [d] (اليوم إن لم يُحدد):
  /// متوسط أقسامه مع البنود اليدوية الظاهرة في ذلك اليوم.
  /// التقدم محفوظ بتاريخ اليوم، فيبدأ من الصفر تلقائيًا عند منتصف الليل.
  double cyclePct(CycleWird w, [DateTime? d]) {
    final day = dayKey(d);
    // الأوراد الإضافية في أيامها (المولد، التسابيح، الصيام) لا تدخل في الاكتمال.
    final es = [
      for (final e in w.entriesOn(d))
        if (!e.extra) e,
    ];
    final l = [
      for (final e in es)
        for (final s in w.entrySections(book, e)) pctOn(s, day),
      for (final e in es)
        if (e.manual)
          (_progress[day]?['x/${w.key}/${e.key}']?.done ?? false) ? 1.0 : 0.0,
    ];
    if (l.isEmpty) return 0;
    return l.reduce((a, b) => a + b) / l.length;
  }

  /// نسبة قراءة ورد اليوم والليلة كله في يوم [d]: لكل دائرة نصيب متساوٍ،
  /// والورد المقروء بعضه يُحسب بقدر ما قُرئ منه.
  double dayPct([DateTime? d]) =>
      dayCycle.fold(0.0, (a, w) => a + cyclePct(w, d)) / dayCycle.length;

  void saveProgressNow() => _saveProgress();

  /// ما لا يأتي تنبيهه إن أُدّي (الصلاة على النبي ﷺ والمولد والكهف والتسابيح):
  /// يُعاد الجدول عند تمامه.
  String? _doneMark;
  void _checkDone() {
    final nabi = dayCycle.firstWhere((w) => w.key == 'nabi');
    final d = [
      cyclePct(nabi) >= 1,
      for (final w in dayCycle)
        for (final e in w.entriesOn())
          if (e.mawlid != null ||
              e.surah != null ||
              e.when?.untilDone == true)
            entryDone(w, e),
    ].join();
    if (_doneMark != null && d != _doneMark) rescheduleReminders();
    _doneMark = d;
  }

  void _saveProgress() {
    if (ready) _checkDone();
    final keys = _progress.keys.toList()..sort();
    while (keys.length > historyDays) {
      _progress.remove(keys.removeAt(0));
    }
    _sp.setString(
      'progress',
      jsonEncode(
        _progress.map(
          (d, m) => MapEntry(d, m.map((k, v) => MapEntry(k, v.toJson()))),
        ),
      ),
    );
  }

  // ---------------- السبحة ----------------
  int subhaCount(int k) => subha.countsOn(dayKey())[k];

  void addSubha(int k) {
    subha.setCount(k, dayKey(), subhaCount(k) + 1);
    saveSubha();
  }

  void resetSubha(int k) {
    subha.setCount(k, dayKey(), 0);
    saveSubha();
  }

  void updateSubha(void Function(SubhaState s) f) {
    f(subha);
    saveSubha();
  }

  void saveSubha() {
    _sp.setString('subha', jsonEncode(subha.toJson()));
    notifyListeners();
  }

  // ---------------- المهام ----------------
  void addTask(String title, String day, {String? time, int? remind}) {
    tasks.items.add(
      OnsTask(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        day: day,
        time: time,
        remind: time == null ? null : remind,
      ),
    );
    _saveTasks();
  }

  void setTaskFilter(TaskFilter f) {
    taskFilter = f;
    _sp.setString('tasksFilter', f.name);
    notifyListeners();
  }

  /// المهام المعروضة في بطاقة «المهام» حسب [taskFilter].
  List<OnsTask> filteredTasks() {
    final today = dayKey();
    switch (taskFilter) {
      case TaskFilter.today:
        return tasks.forDay(today, today);
      case TaskFilter.week:
        final now = dateOnly(DateTime.now());
        // السبت أول الأسبوع كما في التقويم.
        final start = now.subtract(Duration(days: (now.weekday + 1) % 7));
        return tasks.forWeek(
          dayKey(start),
          dayKey(start.add(const Duration(days: 6))),
        );
      case TaskFilter.all:
        return tasks.all();
    }
  }

  void toggleTask(OnsTask t) {
    t.doneOn = t.done ? null : dayKey();
    _saveTasks();
  }

  void updateTask(
    OnsTask t,
    String title,
    String day, {
    String? time,
    int? remind,
  }) {
    t
      ..title = title
      ..day = day
      ..time = time
      ..remind = time == null ? null : remind;
    _saveTasks();
  }

  void restoreTask(OnsTask t, int at) {
    tasks.items.insert(at.clamp(0, tasks.items.length), t);
    _saveTasks();
  }

  void deleteTask(OnsTask t) {
    tasks.items.remove(t);
    _saveTasks();
  }

  void _saveTasks() {
    tasks.prune(dayKey(DateTime.now().subtract(const Duration(days: 30))));
    _sp.setString('tasks', jsonEncode(tasks.toJson()));
    notifyListeners();
    // تنبيهات المهام تُجدول مع تنبيهات الأوراد في مكان واحد.
    rescheduleReminders();
  }

  // ---------------- القراءة والمفضلة ----------------
  void openedSection(Section s) {
    lastRead = s.id;
    _sp.setString('lastRead', s.id);
    notifyListeners();
  }

  void toggleFavorite(String id) => _toggle(favorites, 'favorites', id);
  void toggleSaved(String id) => _toggle(saved, 'saved', id);
  void toggleMediaFavorite(String id) =>
      _toggle(mediaFavorites, 'mediaFavorites', id);

  void _toggle(Set<String> set, String key, String id) {
    set.contains(id) ? set.remove(id) : set.add(id);
    _sp.setStringList(key, set.toList());
    notifyListeners();
  }

  // ---------------- محتوى «من رحاب المسيد» ----------------
  /// يجلب أحدث محتوى منشور؛ يبقى المحفوظ إن تعذّر الاتصال.
  Future<bool> refreshContent() async {
    final c = await ContentStore.remote(_sp);
    if (c == null) return false;
    content = c;
    notifyListeners();
    return true;
  }
}

/// يتيح الوصول إلى الحالة من أي شاشة.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
