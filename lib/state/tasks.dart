/// «مهامي»: مهام اليوم التي يكتبها المستخدم، محفوظة على الجهاز.
class OnsTask {
  final String id;
  String title;

  /// اليوم المقصود، بصيغة dayKey (yyyy-mm-dd).
  String day;

  /// يوم الإنجاز، أو null إن لم تُنجز.
  String? doneOn;

  OnsTask({
    required this.id,
    required this.title,
    required this.day,
    this.doneOn,
  });

  bool get done => doneOn != null;

  Map<String, dynamic> toJson() => {
    'id': id,
    't': title,
    'd': day,
    if (doneOn != null) 'x': doneOn,
  };

  static OnsTask? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], t = j['t'], d = j['d'], x = j['x'];
    if (id is! String || t is! String || d is! String) return null;
    return OnsTask(id: id, title: t, day: d, doneOn: x is String ? x : null);
  }
}

class TaskList {
  final List<OnsTask> items;
  TaskList([List<OnsTask>? items]) : items = items ?? [];

  /// مهام يوم [day] كما تُعرض، وهو اليوم الحالي [today] أو بعده:
  /// في اليوم الحالي تظهر معها كل مهمة سابقة لم تُنجز (مؤجلة)،
  /// وما أُنجز فيه.
  List<OnsTask> forDay(String day, String today) => [
    for (final t in items)
      if (day == today
          ? (t.done ? t.doneOn == today : t.day.compareTo(today) <= 0)
          : t.day == day)
        t,
  ];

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

  /// يُحذف ما أُنجز قبل [oldest] حتى لا تكبر القائمة.
  void prune(String oldest) =>
      items.removeWhere((t) => t.done && t.doneOn!.compareTo(oldest) < 0);

  List<Map<String, dynamic>> toJson() => [for (final t in items) t.toJson()];

  factory TaskList.fromJson(Object? j) => TaskList([
    if (j is List)
      for (final e in j) ?OnsTask.fromJson(e),
  ]);
}
