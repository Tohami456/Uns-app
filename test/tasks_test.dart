import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ons/screens/calendar.dart';
import 'package:ons/screens/tasks.dart';
import 'package:ons/services/times.dart';
import 'package:ons/state/prefs.dart';
import 'package:ons/state/tasks.dart';

import 'app_test.dart' show start, settle;

void main() {
  group('TaskList', () {
    const today = '2026-12-17';
    OnsTask t(String id, String day, [String? doneOn]) =>
        OnsTask(id: id, title: id, day: day, doneOn: doneOn);

    test('today shows its tasks, postponed ones and what was done today', () {
      final l = TaskList([
        t('a', today),
        t('old', '2026-12-15'),
        t('oldDone', '2026-12-15', '2026-12-15'),
        t('doneToday', '2026-12-16', today),
        t('later', '2026-12-19'),
      ]);
      expect(l.forDay(today, today).map((e) => e.id), [
        'old',
        'a',
        'doneToday',
      ]);
      expect(l.forDay('2026-12-19', today).map((e) => e.id), ['later']);
      expect(TaskList.postponed(l.items[1], today), isTrue);
      expect(TaskList.postponed(l.items[0], today), isFalse);
      expect(l.hasOpen('2026-12-18', today), isFalse);
      expect(l.hasOpen('2026-12-19', today), isTrue);
    });

    test('week shows open tasks up to its end and what was done in it', () {
      final l = TaskList([
        t('next', '2026-12-20'),
        t('late', '2026-12-25'),
        t('old', '2026-12-10'),
        t('doneIn', '2026-12-14', '2026-12-14'),
        t('doneBefore', '2026-12-10', '2026-12-11'),
      ]);
      expect(l.forWeek('2026-12-12', '2026-12-18').map((e) => e.id), [
        'old',
        'doneIn',
      ]);
      expect(l.all().first.id, 'old');
      expect(l.all().last.done, isTrue);
    });

    test('tasks sort by day then time', () {
      final l = TaskList([
        OnsTask(id: 'b', title: 'b', day: today, time: '20:30'),
        OnsTask(id: 'a', title: 'a', day: today, time: '08:00'),
        OnsTask(id: 'n', title: 'n', day: today),
      ]);
      expect(l.forDay(today, today).map((e) => e.id), ['n', 'a', 'b']);
      final back = TaskList.fromJson(l.toJson());
      expect(back.items.first.time, '20:30');
    });

    test('reminder fires before the time, only for open timed tasks', () {
      OnsTask r(
        String id,
        String day,
        String? time,
        int? remind, [
        String? doneOn,
      ]) => OnsTask(
        id: id,
        title: id,
        day: day,
        time: time,
        remind: remind,
        doneOn: doneOn,
      );
      final now = DateTime(2026, 12, 17, 9);
      final l = TaskList([
        r('at', '2026-12-17', '10:00', 0),
        r('before', '2026-12-17', '10:00', 15),
        r('past', '2026-12-17', '08:00', 0),
        r('noTime', '2026-12-17', null, 0),
        r('noRemind', '2026-12-17', '12:00', null),
        r('done', '2026-12-17', '11:00', 0, '2026-12-17'),
        r('later', '2026-12-18', '07:30', 15),
      ]);
      expect(l.items[1].remindAt, DateTime(2026, 12, 17, 9, 45));
      expect(l.upcomingReminders(now).map((e) => e.id), [
        'before',
        'at',
        'later',
      ]);
      expect(l.upcomingReminders(now, max: 1), hasLength(1));
      final back = TaskList.fromJson(l.toJson());
      expect(back.items[1].remind, 15);
      expect(back.items[3].remind, 0);
    });

    test('json round trip skips broken entries', () {
      final l = TaskList([t('a', today, today), t('b', today)]);
      final back = TaskList.fromJson([
        ...l.toJson(),
        'x',
        {'id': 1},
      ]);
      expect(back.items.map((e) => (e.id, e.done)), [
        ('a', true),
        ('b', false),
      ]);
    });

    test('prune drops tasks done before the cutoff only', () {
      final l = TaskList([
        t('old', '2026-10-01', '2026-10-01'),
        t('open', '2026-10-01'),
      ]);
      l.prune('2026-11-17');
      expect(l.items.map((e) => e.id), ['open']);
    });
  });

  testWidgets('add, check and delete a task', (tester) async {
    final app = await start(tester);
    final nav = tester.element(find.byType(Scaffold).first);
    Navigator.of(nav)
        .push(MaterialPageRoute(builder: (_) => const TasksScreen()));
    await settle(tester);
    expect(find.textContaining('لا مهام اليوم'), findsOneWidget);

    await tester.tap(find.byKey(const Key('task-add')));
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('task-title')),
      'زيارة الوالدة',
    );
    await tester.tap(find.byKey(const Key('task-save')));
    await settle(tester);
    expect(find.text('زيارة الوالدة'), findsOneWidget);
    expect(app.tasks.items.single.day, app.dayKey());

    await tester.tap(find.byType(Checkbox));
    await settle(tester);
    expect(app.tasks.items.single.done, isTrue);
    expect(find.text('أُنجزت'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert));
    await settle(tester);
    await tester.tap(find.text('حذف'));
    await settle(tester);
    expect(app.tasks.items, isEmpty);
    await tester.tap(find.text('تراجع'));
    await settle(tester);
    expect(app.tasks.items, hasLength(1));
  });

  testWidgets('home shows «مهامي اليوم» only when today has tasks', (
    tester,
  ) async {
    final app = await start(tester);
    expect(find.byType(TodayTasks), findsOneWidget);
    expect(find.byKey(const Key('task-filter-today')), findsNothing);
    app.addTask('مهمة اليوم', app.dayKey());
    await settle(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('task-filter-today')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('مهمة اليوم'), findsOneWidget);
    expect(find.text('٠ من ١ · فتح'), findsOneWidget);
    // مهمة الأسبوع القادم لا تظهر إلا في «جميع المهام».
    app.addTask(
      'بعد أسبوع',
      app.dayKey(DateTime.now().add(const Duration(days: 8))),
    );
    await settle(tester);
    expect(find.text('بعد أسبوع'), findsNothing);
    await tester.tap(find.byKey(const Key('task-filter-all')));
    await settle(tester);
    expect(find.text('بعد أسبوع'), findsOneWidget);
    expect(app.taskFilter, TaskFilter.all);
  });

  testWidgets('calendar marks a day with tasks and lists them', (tester) async {
    final app = await start(tester);
    final now = DateTime.now();
    app.addTask('مهمة الغد', app.dayKey(now.add(const Duration(days: 1))));
    final nav = tester.element(find.byType(Scaffold).first);
    Navigator.of(nav).push(
      MaterialPageRoute(builder: (_) => const Scaffold(body: CalendarScreen())),
    );
    await settle(tester);
    final tomorrow = now.add(const Duration(days: 1));
    // الغد قد يقع في الشهر الهجري التالي.
    if (find.byKey(Key('cal-task-${tomorrow.day}')).evaluate().isEmpty) {
      await tester.tap(find.byIcon(Icons.chevron_right));
      await settle(tester);
    }
    expect(find.byKey(Key('cal-task-${tomorrow.day}')), findsOneWidget);
    await tester.tap(find.byKey(Key('cal-task-${tomorrow.day}')));
    await settle(tester);
    expect(find.text('مهمة الغد'), findsOneWidget);
  });

  testWidgets('calendar switches between hijri and gregorian months', (
    tester,
  ) async {
    final app = await start(tester);
    final nav = tester.element(find.byType(Scaffold).first);
    Navigator.of(nav).push(
      MaterialPageRoute(builder: (_) => const Scaffold(body: CalendarScreen())),
    );
    await settle(tester);
    final now = DateTime.now();
    final h = hijriOf(now, app.prefs.hijriAdjust);
    String title() =>
        tester.widget<Text>(find.byKey(const Key('cal-title'))).data!;
    String greg(DateTime d) => '${gregMonths[d.month - 1]} ${app.num(d.year)}م';
    final hijri = '${h.monthName} ${app.num(h.y)}هـ';

    // الأصل هجري.
    expect(title(), hijri);
    await tester.tap(find.text('ميلادي'));
    await settle(tester);
    expect(title(), greg(now));
    expect(Prefs.decode(app.prefs.encode()).calendarGreg, isTrue);

    // التنقل بالشهر الميلادي، والعودة إلى الهجري من الشهر نفسه.
    await tester.tap(find.byIcon(Icons.chevron_right));
    await settle(tester);
    expect(title(), greg(DateTime(now.year, now.month + 1)));
    await tester.tap(find.byIcon(Icons.chevron_left));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await settle(tester);
    expect(title(), greg(DateTime(now.year, now.month - 1)));
    await tester.tap(find.byIcon(Icons.chevron_right));
    await settle(tester);
    await tester.tap(find.text('هجري'));
    await settle(tester);
    // اليوم ظاهر في الشهر فيُفتح شهره الهجري.
    expect(title(), hijri);
    expect(app.prefs.calendarGreg, isFalse);
    expect(tester.takeException(), isNull);
  });
}
