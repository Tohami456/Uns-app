/// «المهام»: مهام اليوم التي يكتبها المستخدم، محفوظة على الجهاز.
class OnsTask {
  final String id;
  String title;

  /// اليوم المقصود، بصيغة dayKey (yyyy-mm-dd).
  String day;

  /// الوقت المحدد بصيغة HH:mm، أو null إن لم يُحدد.
  String? time;

  /// التنبيه: دقائق قبل الوقت (٠ = عند الموعد)، أو null بلا تنبيه.
  /// لا يعمل إلا للمهمة التي لها وقت.
  int? remind;

  /// يوم الإنجاز، أو null إن لم تُنجز.
  String? doneOn;

  OnsTask({
    required this.id,
    required this.title,
    required this.day,
    this.time,
    this.remind,
    this.doneOn,
  });

  /// لحظة التنبيه، أو null إن لم تكن للمهمة تنبيه صالح.
  DateTime? get remindAt {
    final r = remind, h = time;
    if (r == null || h == null || done) return null;
    final d = DateTime.tryParse(day), p = h.split(':');
    final hh = p.length == 2 ? int.tryParse(p[0]) : null;
    final mm = p.length == 2 ? int.tryParse(p[1]) : null;
    if (d == null || hh == null || mm == null) return null;
    return DateTime(
      d.year,
      d.month,
      d.day,
      hh,
      mm,
    ).subtract(Duration(minutes: r));
  }

  /// للترتيب: اليوم ثم الوقت، وما لا وقت له أول يومه.
  String get sortKey => '$day ${time ?? ''}';

  bool get done => doneOn != null;

  Map<String, dynamic> toJson() => {
    'id': id,
    't': title,
    'd': day,
    if (time != null) 'h': time,
    if (remind != null) 'r': remind,
    if (doneOn != null) 'x': doneOn,
  };

  static OnsTask? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], t = j['t'], d = j['d'], h = j['h'], x = j['x'];
    final r = j['r'];
    if (id is! String || t is! String || d is! String) return null;
    return OnsTask(
      id: id,
      title: t,
      day: d,
      time: h is String ? h : null,
      remind: r is int ? r : null,
      doneOn: x is String ? x : null,
    );
  }
}

/// ما تعرضه بطاقة «المهام» في الرئيسية.
enum TaskFilter {
  today('مهام اليوم'),
  week('الأسبوع الحالي'),
  all('جميع المهام');

  final String label;
  const TaskFilter(this.label);
}

class TaskList {
  final List<OnsTask> items;
  TaskList([List<OnsTask>? items]) : items = items ?? [];

  /// مهام يوم [day] كما تُعرض، وهو اليوم الحالي [today] أو بعده:
  /// في اليوم الحالي تظهر معها كل مهمة سابقة لم تُنجز (مؤجلة)،
  /// وما أُنجز فيه.
  List<OnsTask> forDay(String day, String today) => _sorted([
    for (final t in items)
      if (day == today
          ? (t.done ? t.doneOn == today : t.day.compareTo(today) <= 0)
          : t.day == day)
        t,
  ]);

  /// مهام الأسبوع [weekStart]..[weekEnd] (من السبت إلى الجمعة): ما لم يُنجز
  /// حتى آخره، ومعه المؤجل، وما أُنجز فيه.
  List<OnsTask> forWeek(String weekStart, String weekEnd) => _sorted([
    for (final t in items)
      if (t.done
          ? t.doneOn!.compareTo(weekStart) >= 0
          : t.day.compareTo(weekEnd) <= 0)
        t,
  ]);

  /// كل المهام: غير المنجزة أولًا بترتيب مواعيدها، ثم المنجزة.
  List<OnsTask> all() => _sorted([...items]);

  static List<OnsTask> _sorted(List<OnsTask> l) => l
    ..sort((a, b) {
      if (a.done != b.done) return a.done ? 1 : -1;
      return a.sortKey.compareTo(b.sortKey);
    });

  /// مهام أي يوم: اليوم وما بعده كما في [forDay]، وفي يوم مضى ما أُنجز فيه.
  List<OnsTask> onDay(String day, String today) => day.compareTo(today) >= 0
      ? forDay(day, today)
      : [
          for (final t in items)
            if (t.doneOn == day) t,
        ];

  /// المهمة مؤجلة إن كان يومها قبل اليوم ولم تُنجز.
  static bool postponed(OnsTask t, String today) =>
      !t.done && t.day.compareTo(today) < 0;

  /// هل في اليوم مهام لم تُنجز؟ (للنقطة في شريط الأيام)
  bool hasOpen(String day, String today) =>
      forDay(day, today).any((t) => !t.done);

  /// المهام التي لها تنبيه قادم بعد [now]، الأقرب أولًا، بحد أقصى [max].
  List<OnsTask> upcomingReminders(DateTime now, {int max = 20}) {
    final l = [
      for (final t in items)
        if (t.remindAt?.isAfter(now) ?? false) t,
    ]..sort((a, b) => a.remindAt!.compareTo(b.remindAt!));
    return l.take(max).toList();
  }

  /// يُحذف ما أُنجز قبل [oldest] حتى لا تكبر القائمة.
  void prune(String oldest) =>
      items.removeWhere((t) => t.done && t.doneOn!.compareTo(oldest) < 0);

  List<Map<String, dynamic>> toJson() => [for (final t in items) t.toJson()];

  factory TaskList.fromJson(Object? j) => TaskList([
    if (j is List)
      for (final e in j) ?OnsTask.fromJson(e),
  ]);
}
