import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models.dart';
import '../services/notifications.dart';
import '../services/times.dart';
import 'prefs.dart';

/// تقدّم ورد واحد في يوم واحد.
class SecProgress {
  final Map<String, int> counts;
  bool done;
  SecProgress({Map<String, int>? counts, this.done = false})
    : counts = counts ?? {};

  Map<String, dynamic> toJson() => {'c': counts, 'done': done};
  factory SecProgress.fromJson(Map j) => SecProgress(
    counts: (j['c'] as Map?)?.map(
      (k, v) => MapEntry(k as String, (v as num).toInt()),
    ),
    done: j['done'] == true,
  );
}

class Sebha {
  int phrase;
  int target;
  int count;
  int total;
  Sebha({this.phrase = 0, this.target = 33, this.count = 0, this.total = 0});
  Map<String, dynamic> toJson() => {
    'phrase': phrase,
    'target': target,
    'count': count,
    'total': total,
  };
  factory Sebha.fromJson(Map j) => Sebha(
    phrase: (j['phrase'] as num?)?.toInt() ?? 0,
    target: (j['target'] as num?)?.toInt() ?? 33,
    count: (j['count'] as num?)?.toInt() ?? 0,
    total: (j['total'] as num?)?.toInt() ?? 0,
  );
}

class AppState extends ChangeNotifier {
  late SharedPreferences _sp;
  late AwradBook book;
  Prefs prefs = Prefs();
  late TimesService times;
  Sebha sebha = Sebha();

  /// day -> sectionId -> progress (يُحتفظ بآخر 14 يومًا)
  Map<String, Map<String, SecProgress>> _progress = {};

  bool ready = false;

  Future<void> init() async {
    _sp = await SharedPreferences.getInstance();
    prefs = Prefs.decode(_sp.getString('prefs'));
    times = TimesService(prefs);
    final raw = await rootBundle.loadString('assets/data/awrad.min.json');
    book = AwradBook.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    try {
      final p = jsonDecode(_sp.getString('progress') ?? '{}') as Map;
      _progress = p.map(
        (day, m) => MapEntry(
          day as String,
          (m as Map).map(
            (k, v) => MapEntry(k as String, SecProgress.fromJson(v as Map)),
          ),
        ),
      );
    } catch (_) {
      _progress = {};
    }
    try {
      sebha = Sebha.fromJson(jsonDecode(_sp.getString('sebha') ?? '{}') as Map);
    } catch (_) {}
    ready = true;
    notifyListeners();
    rescheduleReminders();
  }

  // ---------------- prefs ----------------
  void updatePrefs(void Function(Prefs p) f, {bool reschedule = false}) {
    f(prefs);
    _sp.setString('prefs', prefs.encode());
    notifyListeners();
    if (reschedule) rescheduleReminders();
  }

  Future<void> rescheduleReminders() async {
    try {
      await Notifications.instance.reschedule(this);
    } catch (e) {
      debugPrint('reschedule failed: $e');
    }
  }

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

  SecProgress progressOf(Section s, [String? day]) {
    final m = _progress.putIfAbsent(day ?? dayKey(), () => {});
    return m.putIfAbsent(s.id, () => SecProgress());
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

  int countersDone(Section s) {
    final p = progressOf(s);
    return s.counters.where((c) => (p.counts[c.key] ?? 0) >= c.target).length;
  }

  bool isDone(Section s) {
    final p = progressOf(s);
    if (p.done) return true;
    if (s.counters.isEmpty) return false;
    return countersDone(s) >= s.counters.length;
  }

  double pct(Section s) {
    if (progressOf(s).done) return 1;
    if (s.counters.isEmpty) return 0;
    return countersDone(s) / s.counters.length;
  }

  ({int done, int total}) slotStat(String slot) {
    final l = book.bySlot(slot);
    return (done: l.where(isDone).length, total: l.length);
  }

  void saveProgressNow() => _saveProgress();

  void _saveProgress() {
    final keys = _progress.keys.toList()..sort();
    while (keys.length > 14) {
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

  // ---------------- sebha ----------------
  void saveSebha() {
    _sp.setString('sebha', jsonEncode(sebha.toJson()));
    notifyListeners();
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
