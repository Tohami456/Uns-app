import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ons/screens/calendar.dart';
import 'package:ons/screens/tasks.dart';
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
        'a',
        'old',
        'doneToday',
      ]);
      expect(l.forDay('2026-12-19', today).map((e) => e.id), ['later']);
      expect(TaskList.postponed(l.items[1], today), isTrue);
      expect(TaskList.postponed(l.items[0], today), isFalse);
      expect(l.hasOpen('2026-12-18', today), isFalse);
      expect(l.hasOpen('2026-12-19', today), isTrue);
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
    expect(find.text('مهامي اليوم'), findsNothing);
    app.addTask('مهمة اليوم', app.dayKey());
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('مهامي اليوم'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('مهمة اليوم'), findsOneWidget);
    expect(find.text('٠ من ١ · الكل'), findsOneWidget);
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
}
