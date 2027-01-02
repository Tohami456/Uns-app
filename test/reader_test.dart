import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ons/data/day_cycle.dart';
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

  test('verses of hizb al-aman flow together, counted ones stay apart', () {
    final book = AwradBook.fromJson(
      jsonDecode(File('assets/data/awrad.min.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final s = book.sections.firstWhere((s) => s.id == 'hizb_aman');
    List<List<int>> runs(int i) =>
        flowRuns(s.items[i].parts, slotted: true, joinVerses: true);
    // آيتان ثم دعاء، والدعاء في فقرته.
    expect(runs(2), [
      [0, 1],
      [2],
    ]);
    // المعدودة لكلٍّ عدّادها.
    expect(runs(3), [
      [0],
      [1],
      [2],
      [3],
    ]);
    // الدعاء وآياته فقرة واحدة، بنهاية كل آية قوسها.
    for (final i in [4, 5, 6, 7, 8, 9, 10, 14]) {
      expect(runs(i), hasLength(1), reason: '$i');
    }
    // «فقج مخمت» أول فقرة «فالله هو الولي»، في سطر فوق آياتها المتصلة.
    expect(s.items[13].parts.first.text, contains('مَخْمَتٌ'));
    expect(s.items[13].parts[1].text, contains('فَاللهُ هُوَ الْوَلِيُّ'));
    expect(runs(13), [
      [0],
      [1, 2, 3, 4, 5, 6, 7],
    ]);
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

  /// القسم كما يفتحه التطبيق: المكرر محسوب لمجموعته.
  Section sectionOf(AppState app, String id) =>
      app.scoped(app.book.sections.firstWhere((s) => s.id == id));

  Future<AppState> open(
    WidgetTester tester,
    String id, {
    Map<String, Object> saved = const {},
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 780);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(saved);
    final app = AppState();
    await tester.runAsync(app.init);
    final sec = sectionOf(app, id);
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
    return app;
  }

  /// يعدّ الأذكار كلها، وآخر عدّة منها بالضغط كما يفعل القارئ.
  Future<void> countAll(WidgetTester tester, AppState app, Section s) async {
    for (final c in s.counters) {
      app.setCount(s, c.key, c == s.counters.last ? c.target - 1 : c.target);
    }
    await tester.pump();
    final last = find.byType(CounterBlock).last;
    await tester.ensureVisible(last);
    await tester.pump();
    await tester.tap(last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
  }

  testWidgets('a wird with text after its last counter is not completed by it', (
    tester,
  ) async {
    final app = await open(tester, 'hizb_aman');
    final sec = sectionOf(app, 'hizb_aman');
    expect(app.pct(sec), 0);
    await countAll(tester, app, sec);
    expect(app.countOf(sec, sec.counters.last.key), sec.counters.last.target);
    expect(app.isDone(sec), isFalse);
    expect(find.byType(SnackBar), findsNothing);
    final afterCount = app.pct(sec);
    expect(afterCount, inExclusiveRange(.5, .95));

    // النسبة تزيد بالقراءة، ولا تنقص بالرجوع، ولا تبلغ المئة قبل الإتمام.
    final view = find.byType(SingleChildScrollView);
    final pos = tester.widget<SingleChildScrollView>(view).controller!.position;
    pos.jumpTo(pos.maxScrollExtent);
    await tester.pump();
    await tester.pump();
    expect(app.pct(sec), .99);
    expect(find.text('${app.num(99)}٪'), findsOneWidget);
    pos.jumpTo(0);
    await tester.pump();
    expect(app.pct(sec), .99);

    final done = find.text('أتممتُ هذا الورد');
    await tester.ensureVisible(done);
    await tester.pump();
    await tester.tap(done);
    await tester.pump();
    expect(app.isDone(sec), isTrue);
    expect(find.text('${app.num(100)}٪'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a wird ending with a counter is completed by it', (
    tester,
  ) async {
    final app = await open(tester, 'musabbaat_khadriyya');
    final sec = sectionOf(app, 'musabbaat_khadriyya');
    await countAll(tester, app, sec);
    expect(app.isDone(sec), isTrue);
    expect(app.pct(sec), 1);
    expect(find.textContaining('اكتمل ${sec.title}'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('scrolling moves the percentage of a wird without counters', (
    tester,
  ) async {
    final app = await open(tester, 'salawat_dardiriyya');
    final sec = sectionOf(app, 'salawat_dardiriyya');
    final view = find.byType(SingleChildScrollView);
    final pos = tester.widget<SingleChildScrollView>(view).controller!.position;
    pos.jumpTo(pos.maxScrollExtent / 2);
    await tester.pump();
    expect(app.pct(sec), closeTo(.5, .1));
    expect(app.isDone(sec), isFalse);
  });

  testWidgets('days completed by counters in older versions stay completed', (
    tester,
  ) async {
    final book = await open(tester, 'hizb_aman');
    final sec = sectionOf(book, 'hizb_aman');
    final counts = {for (final c in sec.counters) c.key: c.target};
    final app = await open(
      tester,
      'hizb_aman',
      saved: {
        'progress': jsonEncode({
          '2026-12-20': {
            sec.progressKey: {'c': counts, 'done': false},
          },
          '2026-12-21': {
            sec.progressKey: {'c': counts, 'done': false, 'r': .5},
          },
        }),
      },
    );
    expect(app.pctOn(sec, '2026-12-20'), 1);
    expect(app.pctOn(sec, '2026-12-21'), lessThan(1));
  });

  testWidgets('muhasaba done with the morning awrad moves to the duha group', (
    tester,
  ) async {
    final app = await open(
      tester,
      'hizb_aman',
      saved: {
        'progress': jsonEncode({
          '2026-12-20': {
            'x/sabah/محاسبة النفس': {'c': {}, 'done': true},
          },
        }),
      },
    );
    final duha = dayCycle.firstWhere((w) => w.key == 'duha');
    expect(app.entryDone(duha, duha.closing!, DateTime(2026, 12, 20)), isTrue);
  });
}
