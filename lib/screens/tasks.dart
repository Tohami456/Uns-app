import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../services/notifications.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../state/tasks.dart';
import '../ui/theme.dart';

/// «المهام»: قائمة مهام اليوم، بشريط أيام الأسبوع القادم.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  /// اليوم المختار: صفر لليوم، وما بعده للأيام التالية.
  int offset = 0;

  DateTime get _today => dateOnly(DateTime.now());

  ScaffoldMessengerState? _messenger;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.maybeOf(context);
  }

  @override
  void dispose() {
    // لا يبقى شريط «حُذفت… تراجع» معلّقًا بعد مغادرة شاشة المهام.
    _messenger?.hideCurrentSnackBar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final today = app.dayKey();
    final day = _today.add(Duration(days: offset));
    final key = app.dayKey(day);
    final h = hijriOf(day, app.prefs.hijriAdjust);
    final list = app.tasks.forDay(key, today);
    final open = list.where((t) => !t.done).toList();
    final done = list.where((t) => t.done).toList();

    return Scaffold(
      body: Column(
        children: [
          GreenHeader(
            title: 'المهام',
            subtitle:
                '${weekdays[day.weekday - 1]} ${app.num(h.d)} ${h.monthName} ${app.num(h.y)}هـ · ${app.num(day.day)} ${gregMonths[day.month - 1]}',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                _DayStrip(
                  selected: offset,
                  onTap: (i) => setState(() => offset = i),
                ),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Text(
                      offset == 0
                          ? 'لا مهام اليوم.\nأضف ما تريد أن تتذكّره بزر «مهمة».'
                          : 'لا مهام في هذا اليوم.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.muted, height: 1.9),
                    ),
                  ),
                if (open.isNotEmpty) ...[
                  const SecTitle('لم تُنجز'),
                  _Group([for (final t in open) TaskRow(t, today)]),
                ],
                if (done.isNotEmpty) ...[
                  const SecTitle('أُنجزت'),
                  _Group([for (final t in done) TaskRow(t, today)]),
                ],
              ],
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('task-add'),
        backgroundColor: c.green,
        foregroundColor: c.greenInk,
        onPressed: () => _edit(context, day: day),
        icon: const Icon(Icons.add),
        label: const Text('مهمة'),
      ),
    );
  }
}

/// أيام الأسبوع القادم بدءًا من اليوم، بنقطة ذهبية تحت يوم فيه مهام.
class _DayStrip extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onTap;
  const _DayStrip({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final today = app.dayKey();
    final start = dateOnly(DateTime.now());
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Builder(
                  builder: (context) {
                    final d = start.add(Duration(days: i));
                    final on = i == selected;
                    final dot = app.tasks.hasOpen(app.dayKey(d), today);
                    final h = hijriOf(d, app.prefs.hijriAdjust);
                    final fg = on ? c.greenInk : c.ink;
                    return InkWell(
                      key: Key('task-day-$i'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onTap(i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: on ? c.green : null,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Text(
                              i == 0
                                  ? 'اليوم'
                                  : weekdays[d.weekday - 1].substring(2),
                              style: TextStyle(
                                fontSize: 11,
                                color: on ? c.greenInk : c.muted,
                              ),
                            ),
                            Text(
                              app.num(h.d),
                              style: TextStyle(
                                fontFamily: fTitle,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: fg,
                                height: 1.4,
                              ),
                            ),
                            Text(
                              app.num(d.day),
                              style: TextStyle(
                                fontSize: 10,
                                color: on ? c.greenInk : c.muted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: dot
                                    ? (on ? c.greenInk : c.accent)
                                    : Colors.transparent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final List<Widget> rows;
  const _Group(this.rows);
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: c.line),
            rows[i],
          ],
        ],
      ),
    );
  }
}

/// صف مهمة: مربع الشطب والعنوان، ووسم «مؤجلة»، وقائمة التعديل والحذف.
class TaskRow extends StatelessWidget {
  final OnsTask t;
  final String today;
  const TaskRow(this.t, this.today, {super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return InkWell(
      onTap: () => app.toggleTask(t),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(6, 2, 0, 2),
        child: Row(
          children: [
            Checkbox(
              value: t.done,
              activeColor: c.done,
              onChanged: (_) => app.toggleTask(t),
            ),
            // الاسم لا يتجاوز نصف السطر، والباقي «…».
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => Row(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: box.maxWidth / 2),
                      child: Text(
                        t.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          color: t.done ? c.muted : c.ink,
                          decoration: t.done
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (TaskList.postponed(t, today))
                      Container(
                        margin: const EdgeInsetsDirectional.only(end: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: c.goldSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'مؤجلة',
                          style: TextStyle(fontSize: 11, color: c.gold),
                        ),
                      ),
                    // التاريخ الميلادي، وتحته الوقت المحدد.
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          gregLabel(app, t.day),
                          style: TextStyle(fontSize: 12, color: c.muted),
                        ),
                        if (t.time != null)
                          Text(
                            timeLabel(app, t.time!),
                            style: TextStyle(fontSize: 12, color: c.gold),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: c.muted, size: 20),
              onSelected: (v) {
                if (v == 'edit') _edit(context, task: t);
                if (v == 'del') _delete(context, t);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('تعديل')),
                PopupMenuItem(value: 'del', child: Text('حذف')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// يطلب إذن التنبيهات عند أول اختيار تنبيه لمهمة.
Future<void> _askPermission(BuildContext context) async {
  try {
    await Notifications.instance.requestPermission();
  } catch (_) {}
}

/// «١٧ ديسمبر» من مفتاح اليوم.
String gregLabel(AppState app, String day) {
  final d = DateTime.tryParse(day);
  return d == null ? day : '${app.num(d.day)} ${gregMonths[d.month - 1]}';
}

TimeOfDay? _parseTime(String? s) {
  final p = s?.split(':');
  if (p == null || p.length != 2) return null;
  final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
  return h == null || m == null ? null : TimeOfDay(hour: h, minute: m);
}

String _timeKey(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// «٨:٣٠ م» من HH:mm.
String timeLabel(AppState app, String time) {
  final t = _parseTime(time);
  return t == null ? time : app.fmtTime(DateTime(2000, 1, 1, t.hour, t.minute));
}

void _delete(BuildContext context, OnsTask t) {
  final app = AppScope.of(context);
  final i = app.tasks.items.indexOf(t);
  app.deleteTask(t);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('حُذفت «${t.title}»'),
        // منذ Flutter 3.29 يبقى الشريط ذو الزر ظاهرًا حتى يُغلق يدويًا؛
        // هنا يختفي وحده بعد أربع ثوانٍ.
        persist: false,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'تراجع',
          onPressed: () => app.restoreTask(t, i),
        ),
      ),
    );
}

/// نافذة إضافة مهمة أو تعديلها: العنوان واليوم.
Future<void> _edit(BuildContext context, {OnsTask? task, DateTime? day}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _TaskSheet(task: task, day: day),
  );
}

class _TaskSheet extends StatefulWidget {
  final OnsTask? task;
  final DateTime? day;
  const _TaskSheet({this.task, this.day});
  @override
  State<_TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<_TaskSheet> {
  late final title = TextEditingController(text: widget.task?.title ?? '');
  late DateTime day;
  TimeOfDay? time;
  int? remind;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    time = _parseTime(t?.time);
    remind = t?.remind;
    day = t != null
        ? (DateTime.tryParse(t.day) ?? dateOnly(DateTime.now()))
        : (widget.day ?? dateOnly(DateTime.now()));
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  void _save() {
    final app = AppScope.of(context);
    final text = title.text.trim();
    if (text.isEmpty) return;
    final t = widget.task;
    final hm = time == null ? null : _timeKey(time!);
    if (t == null) {
      app.addTask(text, app.dayKey(day), time: hm, remind: remind);
    } else {
      app.updateTask(t, text, app.dayKey(day), time: hm, remind: remind);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final today = dateOnly(DateTime.now());
    final tomorrow = today.add(const Duration(days: 1));
    final other = day != today && day != tomorrow;
    final h = hijriOf(day, app.prefs.hijriAdjust);
    Widget chip(String label, bool on, VoidCallback tap) => ChoiceChip(
      label: Text(label),
      selected: on,
      showCheckmark: false,
      selectedColor: c.green,
      labelStyle: TextStyle(color: on ? c.greenInk : c.ink),
      onSelected: (_) => tap(),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.task == null ? 'مهمة جديدة' : 'تعديل المهمة',
            style: TextStyle(
              fontFamily: fTitle,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: c.greenText,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('task-title'),
            controller: title,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: const InputDecoration(
              hintText: 'ما الذي تريد أن تتذكّره؟',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          Text('اليوم', style: TextStyle(fontSize: 13, color: c.muted)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              chip('اليوم', day == today, () => setState(() => day = today)),
              chip(
                'غدًا',
                day == tomorrow,
                () => setState(() => day = tomorrow),
              ),
              chip(
                other
                    ? '${weekdays[day.weekday - 1]} ${app.num(h.d)} ${h.monthName}'
                    : 'من التقويم',
                other,
                () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: day.isBefore(today) ? today : day,
                    firstDate: today,
                    lastDate: today.add(const Duration(days: 365)),
                  );
                  if (d != null) setState(() => day = dateOnly(d));
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('الوقت', style: TextStyle(fontSize: 13, color: c.muted)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              chip(
                'بلا وقت',
                time == null,
                () => setState(() {
                  time = null;
                  remind = null;
                }),
              ),
              chip(
                time == null
                    ? 'تحديد الوقت'
                    : app.fmtTime(
                        DateTime(2000, 1, 1, time!.hour, time!.minute),
                      ),
                time != null,
                () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: time ?? TimeOfDay.now(),
                  );
                  if (t != null) setState(() => time = t);
                },
              ),
            ],
          ),
          if (time != null && !kIsWeb) ...[
            const SizedBox(height: 14),
            Text('التنبيه', style: TextStyle(fontSize: 13, color: c.muted)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                chip('بلا تنبيه', remind == null, () async {
                  setState(() => remind = null);
                }),
                chip('عند الموعد', remind == 0, () async {
                  await _askPermission(context);
                  setState(() => remind = 0);
                }),
                chip('قبله بـ${app.num(15)} دقيقة', remind == 15, () async {
                  await _askPermission(context);
                  setState(() => remind = 15);
                }),
              ],
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('task-save'),
            style: FilledButton.styleFrom(
              backgroundColor: c.green,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _save,
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}

/// بطاقة «مهام اليوم» في الرئيسية: لا تظهر إلا إن كان لليوم مهام.
///
/// ما دامت الرئيسية مغطاة بصفحة أخرى تبقى البطاقة كما هي، وتتحدّث عند
/// العودة إليها: إضافة عقد جديدة لشجرة الوصول (Semantics) في صفحة مخفية
/// تُسقط Flutter.
class TodayTasks extends StatefulWidget {
  const TodayTasks({super.key});
  @override
  State<TodayTasks> createState() => _TodayTasksState();
}

class _TodayTasksState extends State<TodayTasks> {
  Widget? last;

  @override
  Widget build(BuildContext context) {
    final shown = ModalRoute.isCurrentOf(context) ?? true;
    if (!shown && last != null) return last!;
    return last = _build(context);
  }

  Widget _build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    if (app.tasks.items.isEmpty) return const SizedBox.shrink();
    final today = app.dayKey();
    final list = app.filteredTasks();
    final done = list.where((t) => t.done).length;
    final shown = list.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(child: SecTitle('المهام')),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextButton(
                key: const Key('today-tasks-all'),
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const TasksScreen())),
                child: Text(
                  '${app.num(done)} من ${app.num(list.length)} · فتح',
                  style: TextStyle(color: c.gold, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              for (final f in TaskFilter.values)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(
                    key: Key('task-filter-${f.name}'),
                    label: Text(f.label),
                    selected: app.taskFilter == f,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    selectedColor: c.green,
                    labelStyle: TextStyle(
                      fontSize: 13,
                      color: app.taskFilter == f ? c.greenInk : c.ink,
                    ),
                    onSelected: (_) => app.setTaskFilter(f),
                  ),
                ),
            ],
          ),
        ),
        if (list.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                app.taskFilter == TaskFilter.today
                    ? 'لا مهام اليوم.'
                    : 'لا مهام هذا الأسبوع.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted),
              ),
            ),
          )
        else
          _Group([for (final t in shown) TaskRow(t, today)]),
      ],
    );
  }
}
