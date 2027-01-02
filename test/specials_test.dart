import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ons/data/day_cycle.dart';
import 'package:ons/data/quran.dart';
import 'package:ons/data/specials.dart';
import 'package:ons/screens/more.dart' show push;
import 'package:ons/screens/fast_intent.dart';
import 'package:ons/screens/mawlid.dart';
import 'package:ons/state/app_state.dart';
import 'package:ons/ui/theme.dart';
import 'package:ons/widgets/done_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ons/screens/specials.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// الأحد ٢٧ ديسمبر ٢٠٢٦ (١٨ رجب ١٤٤٨) وما بعده.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppState app;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    app = AppState();
    await app.init();
  });
  DateTime slot(DateTime d, String s) => app.times.forDay(d).slots[s]!;
  List<SpecialReminder> of(SpecialKind k, DateTime now, {int days = 6}) => [
    for (final r in specialReminders(app, now, days: days))
      if (r.kind == k) r,
  ];
  final sun = DateTime(2026, 12, 27, 9);

  test('each mawlid has its own reminder on its night', () {
    final l = of(SpecialKind.mawlid, sun);
    expect(l.map((r) => r.payload), ['mawlid:samman', 'mawlid:barzanji']);
    expect(l.map((r) => r.at.weekday), [DateTime.sunday, DateTime.thursday]);
    expect(l.last.title, 'الليلة ليلة الجمعة: المولد البرزنجي');
    expect(l.first.at, slot(sun, 'maghrib').add(specialDelay));
  });

  test('fasting the evening before, never on top of another reminder', () {
    final l = of(SpecialKind.fast, sun);
    expect(l.first.title, contains('صيام الاثنين'));
    expect(l.first.at, slot(sun, 'isha').add(specialDelay));
    final busy = [slot(sun, 'isha').add(specialDelay)];
    final all = specialReminders(app, sun, busy: busy);
    final times = [...busy, for (final r in all) r.at]..sort();
    for (var i = 1; i < times.length; i++) {
      expect(times[i].difference(times[i - 1]).inMinutes >= 5, isTrue);
    }
  });

  test('tasabih: Thursday only', () {
    final l = of(SpecialKind.tasabih, DateTime(2027, 1, 2, 9));
    expect(l.map((r) => r.at.weekday), [DateTime.thursday]);
  });

  test('occasions: the night itself, or the evening before the day', () {
    // ليلة ٢٧ رجب ١٤٤٨، وعيد الفطر، وعرفة (يكفيها تنبيه الصيام).
    final all = of(SpecialKind.occasion, sun, days: 160);
    expect(all.first.title, 'الليلة: ذكرى الإسراء والمعراج');
    expect(
      all.any((r) => r.title.contains('غدًا إن شاء الله: عيد الفطر')),
      true,
    );
    expect(all.any((r) => r.title.contains('عرفة')), isFalse);
    expect(all.any((r) => r.title.contains('عيد الأضحى')), isTrue);
  });

  test('al-Kahf: from Thursday maghrib to Friday maghrib, once', () {
    final thu = DateTime(2026, 12, 31), fri = DateTime(2027, 1, 1);
    DateTime maghrib(DateTime d) => app.times.forDay(d).prayers['maghrib']!;
    bool bar(DateTime d) =>
        specialsNow(app, d).any((s) => s.kind == SpecialKind.kahf);
    const minute = Duration(minutes: 1);
    expect(bar(maghrib(thu).subtract(minute)), isFalse);
    expect(bar(maghrib(thu)), isTrue);
    expect(bar(DateTime(2027, 1, 1, 1)), isTrue);
    expect(bar(maghrib(fri).subtract(minute)), isTrue);
    expect(bar(maghrib(fri)), isFalse);

    final l = of(SpecialKind.kahf, sun);
    expect(l.map((r) => r.at.weekday), [DateTime.thursday, DateTime.friday]);
    expect(l.first.at.isAfter(maghrib(thu)), isTrue);
    expect(l.last.at.isBefore(maghrib(fri)), isTrue);

    // علامة الليلة هي علامة اليوم، ولا تمتد إلى الأسبوع التالي.
    final k = kahfDue(app, DateTime(2026, 12, 31, 22))!;
    app.toggleEntry(k.group, k.entry, k.day);
    expect(bar(DateTime(2027, 1, 1, 10)), isFalse);
    expect(of(SpecialKind.kahf, sun), isEmpty);
    expect(bar(DateTime(2027, 1, 7, 22)), isTrue);
  });

  testWidgets('tapping the Kahf bar opens the whole surah offline', (
    tester,
  ) async {
    app.quran = QuranStore(cache: MemoryQuranCache(), fetch: (_) async => null);
    final s = [
      for (final x in specialsNow(app, DateTime(2027, 1, 1, 10)))
        if (x.kind == SpecialKind.kahf) x,
    ];
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(body: SpecialBar(s)),
        ),
      ),
    );
    final ayat = List<String>.from(
      (jsonDecode(File('content/quran/018.json').readAsStringSync())
              as Map)['ayat']
          as List,
    );
    expect(ayat, hasLength(110));
    await tester.tap(find.text('اليوم'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    expect(find.text('سورة الكهف'), findsOneWidget);
    expect(find.textContaining(ayat.first), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining(ayat.last),
      800,
      maxScrolls: 200,
    );
  });

  test('switches turn each kind off', () {
    app.prefs
      ..mawlidRemind = false
      ..kahfRemind = false
      ..fastRemind = false
      ..tasabihRemind = false
      ..occasionRemind = false;
    expect(specialReminders(app, sun, days: 60), isEmpty);
  });

  test('the bar: mawlid at its night, then fasting, else nothing', () {
    expect(specialsNow(app, sun), isEmpty);
    final mg = slot(sun, 'maghrib');
    expect(specialsNow(app, mg).single.entry.mawlid, 'samman');
    // الثلاثاء: لا شيء. الأربعاء بعد العشاء: صيام الخميس، حتى فجره.
    expect(specialsNow(app, DateTime(2026, 12, 29, 22)), isEmpty);
    final wed = specialsNow(app, DateTime(2026, 12, 30, 22)).single;
    expect((wed.name, wed.when), ('صيام الخميس', 'غدًا'));
    expect(specialsNow(app, DateTime(2026, 12, 31, 2)).single.when, 'اليوم');
    expect(specialsNow(app, DateTime(2026, 12, 31, 12)), isEmpty);
    // اجتماع وردين: كلاهما ظاهر. والتسابيح لا تظهر السبت.
    List<SpecialKind> at(DateTime d) => [
      for (final s in specialsNow(app, d)) s.kind,
    ];
    expect(at(DateTime(2026, 12, 27, 22)), [
      SpecialKind.mawlid,
      SpecialKind.fast,
    ]);
    expect(at(DateTime(2026, 12, 31, 22)), [
      SpecialKind.mawlid,
      SpecialKind.kahf,
      SpecialKind.tasabih,
    ]);
    expect(at(DateTime(2027, 1, 2, 22)), isEmpty);
  });

  test('a mawlid ticked today leaves the bar and the reminders', () {
    final now = DateTime.now();
    final w = dayCycle.firstWhere((w) => w.key == 'maghrib');
    final e = w.entries.where((e) => e.mawlid != null && e.on(now)).firstOrNull;
    if (e == null) return; // لا مولد في يوم تشغيل الاختبار.
    final at = slot(now, 'maghrib');
    app.toggleEntry(w, e);
    expect(
      specialsNow(app, at).any((s) => s.kind == SpecialKind.mawlid),
      isFalse,
    );
    expect(
      of(SpecialKind.mawlid, DateTime(now.year, now.month, now.day), days: 1),
      isEmpty,
    );
  });

  test('answering the fasting page hides its bar and its reminder', () {
    final night = DateTime(2026, 12, 30, 22), thu = DateTime(2026, 12, 31);
    expect(specialsNow(app, night).single.kind, SpecialKind.fast);
    app.setFastIntent(thu, false);
    expect(specialsNow(app, night), isEmpty);
    expect(app.fastIntent(thu), isFalse);
    // جواب يوم لا يُسكت غيره.
    expect(app.fastIntent(DateTime(2027, 1, 4)), isNull);
    expect(of(SpecialKind.fast, DateTime(2026, 12, 30, 9), days: 1), isEmpty);
  });

  testWidgets('fasting page: two choices, then back', (tester) async {
    final day = DateTime(2026, 12, 28);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => push(context, FastIntentScreen(day: day)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('صيام الاثنين'), findsOneWidget);
    expect(find.text('ليس هذه المرة'), findsOneWidget);
    await tester.tap(find.byKey(const Key('fast-yes')));
    await tester.pumpAndSettle();
    expect(find.byType(FastIntentScreen), findsNothing);
    expect(app.fastIntent(day), isTrue);
  });

  testWidgets('the done button at the end of a mawlid marks its day', (
    tester,
  ) async {
    final w = dayCycle.firstWhere((w) => w.key == 'maghrib');
    final e = w.entries.firstWhere((e) => e.mawlid == 'samman');
    final day = DateTime(2026, 12, 27);
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(body: MawlidDone((group: w, entry: e, day: day))),
        ),
      ),
    );
    await tester.tap(find.text('أتممتُ هذا الورد'));
    await tester.pump();
    expect(find.text('تمّ هذا الورد اليوم'), findsOneWidget);
    expect(app.entryDone(w, e, day), isTrue);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('tapping the bar opens the mawlid', (tester) async {
    final s = specialsNow(app, DateTime(2026, 12, 27, 21));
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(body: SpecialBar(s)),
        ),
      ),
    );
    // نص المولد يُقرأ من ملفه قبل اللمس.
    await tester.runAsync(MawlidBook.load);
    await tester.tap(find.text('الليلة'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MawlidReader), findsOneWidget);
  });
}
