import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ons/data/models.dart';
import 'package:ons/screens/reader.dart';
import 'package:ons/state/app_state.dart';
import 'package:ons/ui/theme.dart';

void main() {
  testWidgets('counts over 150 run to the target with one tap', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppState();
    await tester.runAsync(app.init);
    final sec = app.book.sections.firstWhere(
      (s) =>
          s.slot == 'maghrib' &&
          s.counters.any((c) => c.target > fastThreshold),
    );
    final c = sec.counters.firstWhere((c) => c.target > fastThreshold);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: ReaderScreen(section: sec),
          ),
        ),
      ),
    );
    final hint = find.text('اضغط مرة ويكتمل العدّ تلقائيًا');
    await tester.ensureVisible(hint.first);
    await tester.pump();
    await tester.tap(hint.first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final mid = app.countOf(sec, c.key);
    expect(mid > 0 && mid < c.target, isTrue, reason: 'mid=$mid');
    // لا يكتمل بالسرعة القديمة (أقل من خمس ثوان).
    await tester.pump(const Duration(seconds: 5));
    expect(app.countOf(sec, c.key), lessThan(c.target ~/ 2));
    await tester.pump(const Duration(seconds: 18));
    expect(app.countOf(sec, c.key), c.target);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('normal counter needs one tap per count', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppState();
    await tester.runAsync(app.init);
    final sec = app.book.bySlot('dhuhr').first;
    final c = sec.counters.first;
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: ReaderScreen(section: sec),
        ),
      ),
    );
    await tester.tap(find.byType(CounterBlock).first);
    await tester.pump();
    expect(app.countOf(sec, c.key), 1);
  });

  testWidgets('completing a counter never skips the text after it', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppState();
    await tester.runAsync(app.init);
    final sec = app.book.bySlot('dhuhr').first;
    final c = sec.counters.first;
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: ReaderScreen(section: sec),
        ),
      ),
    );
    final block = find.byType(CounterBlock).first;
    await tester.ensureVisible(block);
    await tester.pump();
    for (var i = 0; i < c.target; i++) {
      await tester.tap(block);
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(seconds: 1));
    expect(app.countOf(sec, c.key), c.target);
    final viewTop = tester.getRect(find.byType(SingleChildScrollView)).top;
    expect(tester.getRect(block).bottom, greaterThan(viewTop));
  });

  testWidgets('the small arrow moves one page down', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppState();
    await tester.runAsync(app.init);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: ReaderScreen(section: app.book.bySlot('dhuhr').first),
        ),
      ),
    );
    await tester.pump();
    final view = find.byType(SingleChildScrollView);
    final scroll = tester.widget<SingleChildScrollView>(view).controller!;
    await tester.tap(find.byTooltip('إلى أسفل'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(scroll.offset, greaterThan(0));
  });

  testWidgets('al-jaysh al-mansur fits a small phone and can be completed', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final app = AppState();
    await tester.runAsync(app.init);
    final sec = app.book.sections.firstWhere((s) => s.id == 'jaysh_mansur');
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: ReaderScreen(section: sec),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    final done = find.text('أتممتُ هذا الورد');
    await tester.ensureVisible(done);
    await tester.pump();
    await tester.tap(done);
    await tester.pump();
    expect(app.isDone(sec), isTrue);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the completion message never covers the next button', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({});
    final app = AppState();
    await tester.runAsync(() async {
      // خطوط التطبيق الفعلية، ليكون عدد أسطر الرسالة كما على الجهاز.
      final fonts =
          jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
      for (final f in fonts) {
        final loader = FontLoader(f['family'] as String);
        for (final x in f['fonts'] as List) {
          loader.addFont(rootBundle.load(x['asset'] as String));
        }
        await loader.load();
      }
      await app.init();
    });
    // أطول العناوين: رسالته أكثر أسطرًا.
    final slotted = app.book.sections.where((s) => s.slot != null).toList();
    final sec = slotted
        .take(slotted.length - 1) // الأخير لا «التالي» بعده
        .where((s) => s.kind == 'wird')
        .reduce((a, b) => b.title.length > a.title.length ? b : a);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: ReaderScreen(section: sec),
          ),
        ),
      ),
    );
    await tester.pump();
    final done = find.text('أتممتُ هذا الورد');
    await tester.ensureVisible(done);
    await tester.pump();
    await tester.tap(done);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    final next = find.byType(OutlinedButton);
    // الجزء المرئي من الرسالة (SnackBar نفسه قد يشمل هامشًا حوله).
    final message = find.descendant(
      of: find.byType(SnackBar),
      matching: find.byType(Material),
    );
    expect(
      tester.getRect(next).bottom,
      lessThanOrEqualTo(tester.getRect(message.first).top),
    );
    await tester.tap(next);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester.widget<ReaderScreen>(find.byType(ReaderScreen).last).section.id,
      isNot(sec.id),
    );
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('text after a * continues on the same line', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppState();
    await tester.runAsync(app.init);

    // الجداول: كل جزء ينتهي بـ * يتصل بما بعده ما لم يكن معدودًا أو ملاحظة،
    // والمجموعات تغطي كل الأجزاء بترتيبها دون حذف.
    var joined = 0;
    for (final s in app.book.sections) {
      for (final it in s.items) {
        if (it.type != ItemType.text && it.type != ItemType.instruction) {
          continue;
        }
        final runs = flowRuns(it.parts, slotted: s.slot != null);
        expect(
          [for (final r in runs) ...r],
          [for (var i = 0; i < it.parts.length; i++) i],
          reason: s.id,
        );
        for (final r in runs) {
          for (var k = 0; k < r.length - 1; k++) {
            expect(it.parts[r[k]].text.trimRight().endsWith('*'), isTrue);
          }
          joined += r.length - 1;
        }
        for (var i = 0; i + 1 < it.parts.length; i++) {
          final a = it.parts[i], b = it.parts[i + 1];
          bool mergeable(WirdPart p) =>
              !p.isNote && p.raw == null && !(p.counted && s.slot != null);
          if (a.text.trimRight().endsWith('*') &&
              mergeable(a) &&
              mergeable(b)) {
            expect(
              runs.any((r) => r.contains(i) && r.contains(i + 1)),
              isTrue,
              reason: '${s.id} $i',
            );
          }
        }
      }
    }
    expect(joined, greaterThan(350));

    final sec = app.book.sections.firstWhere((s) => s.id == 'sirr_asrar');
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: ReaderScreen(section: sec),
          ),
        ),
      ),
    );
    await tester.pump();
    // أول بند نصي: «… الرحيم *» ثم «اللهم …» في فقرة واحدة، والنص هو نصّ الجزأين.
    final parts = sec.items.firstWhere((i) => i.type == ItemType.text).parts;
    final start =
        '${parts[0].text.trim()} ${parts[1].text.trim().substring(0, 20)}';
    final first = find.byWidgetPredicate((w) {
      if (w is! Text) return false;
      return (w.textSpan?.toPlainText() ?? w.data ?? '').startsWith(start);
    });
    await tester.pump();
    expect(first, findsOneWidget);
  });
}
