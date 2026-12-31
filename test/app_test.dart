import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ons/data/categories.dart';
import 'package:ons/data/content.dart';
import 'package:ons/data/day_cycle.dart';
import 'package:ons/data/models.dart';
import 'package:ons/services/times.dart';
import 'package:ons/data/quran.dart';
import 'package:ons/main.dart';
import 'package:ons/screens/mawlid.dart';
import 'package:ons/screens/more.dart';
import 'package:ons/screens/muhasaba.dart';
import 'package:ons/screens/nusus_card.dart';
import 'package:ons/screens/reader.dart';
import 'package:ons/screens/subha.dart';
import 'package:ons/screens/tasks.dart';
import 'package:ons/screens/wafa.dart';
import 'package:ons/state/app_state.dart';
import 'package:ons/state/prefs.dart';
import 'package:ons/state/stats.dart';
import 'package:ons/state/subha.dart';
import 'package:ons/ui/line_icon.dart';

Future<void> loadFonts() async {
  const files = {
    'Naskh': ['NotoNaskhArabic-Regular', 'NotoNaskhArabic-Bold'],
    'Amiri': ['Amiri-Regular', 'Amiri-Bold'],
  };
  for (final f in files.entries) {
    final l = FontLoader(f.key);
    for (final n in f.value) {
      l.addFont(rootBundle.load('assets/fonts/$n.ttf'));
    }
    await l.load();
  }
}

/// يشغّل التطبيق على شاشة جوال.
Future<AppState> start(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final app = AppState();
  await tester.runAsync(() async {
    await loadFonts();
    await app.init();
  });
  // الموقع محدد مسبقًا حتى لا تغطي نافذة اختيار المدينة الشاشة.
  app.prefs.locationSet = true;
  // المصحف من ملفات المستودع بدل الشبكة.
  app.quran = QuranStore(
    cache: MemoryQuranCache(),
    fetch: (url) async =>
        File('content/quran/${url.pathSegments.last}').readAsBytesSync(),
  );
  await tester.pumpWidget(OnsApp(state: app));
  await tester.pump(const Duration(seconds: 1));
  return app;
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  final book = AwradBook.fromJson(
    jsonDecode(File('assets/data/awrad.min.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('every category entry points at a real section', () {
    for (final c in wirdCategories) {
      for (final e in c.entries) {
        expect(e.sections(book).length, e.ids.length, reason: e.label);
      }
    }
    final inCategories = {
      for (final c in wirdCategories)
        for (final e in c.entries) ...e.ids,
    };
    expect(
      inCategories.length +
          bookExtras(book).length +
          hiddenSections.length +
          maghribOnly.length,
      book.sections.length,
    );
  });

  test('all line icons parse', () {
    final icons = [
      Ic.home,
      Ic.awrad,
      Ic.subha,
      Ic.quran,
      Ic.wafa,
      Ic.mosque,
      Ic.sunset,
      Ic.sahar,
      Ic.sunrise,
      Ic.dome,
      Ic.rug,
      Ic.shield,
      Ic.book,
      Ic.noon,
      Ic.afternoon,
      Ic.moon,
      Ic.heart,
      Ic.mic,
      Ic.wave,
      Ic.news,
      Ic.compass,
      Ic.calendar,
      Ic.dua,
      Ic.bell,
    ];
    for (final d in icons) {
      // نفحص نقاط المنحنى نفسه؛ فحدود المسار تشمل نقاط التحكم.
      for (final m in parseSvgPath(d).computeMetrics()) {
        for (var i = 0; i <= 20; i++) {
          final p = m.getTangentForOffset(m.length * i / 20)!.position;
          expect(
            p.dx >= 0 && p.dy >= 0 && p.dx <= 24 && p.dy <= 24,
            isTrue,
            reason: '$d $p',
          );
        }
      }
    }
  });

  test('arabic digits are the default, also for older saved settings', () {
    expect(Prefs().arabicDigits, isTrue);
    expect(Prefs.decode('{"arabicDigits":false}').arabicDigits, isTrue);
    expect(Prefs.decode('{"v":2,"arabicDigits":false}').arabicDigits, isFalse);
    // صوت الجرس يُحفظ، والأصل نغمة أُنْس (ومنها من لم يختر بعد).
    final ps = Prefs()..reminderSound['asr'] = 'vibrate';
    final back = Prefs.decode(ps.encode());
    expect(back.soundOf('asr'), 'vibrate');
    expect(back.soundOf('maghrib'), 'uns');
    expect(Prefs.decode('{}').soundOf('sahar'), 'uns');
  });

  test('subha counts restart each day and past days are kept', () {
    final s = SubhaState();
    s.setCount(2, '2026-12-03', 70);
    expect(s.countsOn('2026-12-03')[2], 70);
    expect(s.countsOn('2026-12-04')[2], 0);
    expect(subhaPct(s, '2026-12-03'), closeTo(.7, 1e-9));
    s.wirdOn[2] = true;
    s.wird[2] = 140;
    expect(subhaPct(s, '2026-12-03'), closeTo(.5, 1e-9));
    final back = SubhaState.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map);
    expect(back.countsOn('2026-12-03')[2], 70);
    expect(back.target(2), 140);
  });

  test('subha keeps counts per formula after the order changed', () {
    // حفظ قديم بالترتيب السابق: كمالية، نورية، تهليل، الله، حسبلة، استغفار.
    final old = {
      'phrase': 5,
      'wirdOn': [false, false, true, false, false, true],
      'wird': [0, 0, 100, 0, 0, 33],
      'log': {
        '2026-12-03': [1, 2, 3, 4, 5, 6],
      },
    };
    final s = SubhaState.fromJson(old);
    int at(String id) => subhaList.indexWhere((f) => f.id == id);
    expect(subhaList.length, 9);
    expect(s.custom, '');
    expect(s.phrase, at('istighfar'));
    final c = s.countsOn('2026-12-03');
    expect(c[at('kamaliya')], 1);
    expect(c[at('tahlil')], 3);
    expect(c[at('allah')], 4);
    expect(c[at('hasbala')], 5);
    expect(c[at('istighfar')], 6);
    expect(c[at('unsiya')], 0);
    expect(s.target(at('tahlil')), 100);
    expect(s.target(at('istighfar')), 33);
    final back = SubhaState.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map);
    expect(back.countsOn('2026-12-03'), c);
    expect(back.phrase, s.phrase);
  });

  test('the user formula is kept with its own count', () {
    final s = SubhaState(custom: 'سُبْحَانَ اللَّهِ');
    s.setCount(customSubha, '2026-12-03', 9);
    final back = SubhaState.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map);
    expect(back.text(customSubha), 'سُبْحَانَ اللَّهِ');
    expect(back.countsOn('2026-12-03')[customSubha], 9);
    expect(subhaList[customSubha - 1].id, 'allah');
  });

  test('typed digits are accepted in either script', () {
    expect(asciiDigits('١٠0٠ تسبيحة'), '1000');
  });

  test('content keeps valid items only', () {
    final c = Content.parse(
      '{"lessons":[{"title":"a","url":"https://x.test/a.mp3","type":"audio"},'
      '{"title":"b","url":"http://x.test"}],'
      '"news":[{"title":"old","date":"2026-01-01"},{"title":"new","date":"2026-02-01"}]}',
    );
    expect(c.lessons.length, 1);
    expect(c.news.first.title, 'new');
    expect(() => Content.parse('[]'), throwsFormatException);
    final ch = Content.parse(
      '{"channels":[{"title":"t","url":"https://t.me/s/abc"},{"title":"x","url":"t.me/y"}]}',
    ).channels;
    expect(ch.length, 1);
    expect(ch.first.telegramName, 'abc');
  });

  testWidgets('the news tile opens the Facebook page card', (tester) async {
    await start(tester, size: const Size(390, 3600));
    await tester.tap(find.text('أخبار المسيد'));
    await settle(tester);
    expect(find.text('فتح الصفحة في فيسبوك'), findsOneWidget);
    // لا تصنيف ولا تنبيه فراغ ما لم تُنشر أخبار.
    expect(find.text('المريدون'), findsNothing);
    expect(find.textContaining('لا أخبار منشورة'), findsNothing);
  });

  testWidgets('page news show without empty categories', (tester) async {
    final app = await start(tester, size: const Size(390, 3600));
    app.content = app.content.withNews(
      Content.parse(
        '{"news":[{"title":"خبر","body":"نص","date":"2026-12-20",'
        '"url":"https://www.facebook.com/1","image":"http://x.test/a.jpg"}]}',
      ).news,
    );
    expect(app.content.news.single.image, isEmpty);
    await tester.tap(find.text('أخبار المسيد'));
    await settle(tester);
    expect(find.text('المريدون'), findsNothing);
    expect(find.text('المزيد في صفحة فيسبوك'), findsOneWidget);
    await tester.tap(find.text('خبر'));
    await settle(tester);
    expect(find.text('عرض المنشور في فيسبوك'), findsOneWidget);
  });

  test('a news page needs a title and an https link', () {
    NewsPage? p(String j) => Content.parse('{"newsPage":$j}').newsPage;
    expect(p('{"title":"a","url":"https://x.test"}')?.title, 'a');
    expect(p('{"title":"a","url":"http://x.test"}'), isNull);
    expect(p('null'), isNull);
  });

  testWidgets('the gold line shows the day percent and opens wafa', (
    tester,
  ) async {
    final app = await start(tester);
    String pct() => tester.widget<Text>(find.byKey(const Key('day-pct'))).data!;
    expect(pct(), '${app.num(0)}٪');

    // إتمام ورد واحد يرفع نسبة اليوم، ولا يغيّر يوم أمس.
    final w = dayCycle.first;
    for (final s in w.sections(app.book)) {
      app.markDone(s);
    }
    await settle(tester);
    expect(app.dayPct(), closeTo(app.cyclePct(w) / dayCycle.length, .1));
    expect(app.dayPct(), greaterThan(0));
    final now = DateTime.now();
    expect(app.dayPct(DateTime(now.year, now.month, now.day - 1)), 0);

    // المئة لا تظهر إلا عند تمام كل الأوراد.
    for (final w in dayCycle) {
      for (final s in w.sections(app.book)) {
        app.markDone(s);
      }
    }
    for (final w in dayCycle) {
      for (final e in w.entriesOn().where((e) => e.manual && !e.extra)) {
        expect(app.dayPct(), lessThan(1));
        app.toggleEntry(w, e);
      }
    }
    await settle(tester);
    expect(pct(), '${app.num(100)}٪');

    await tester.tap(find.byKey(const Key('home-wafa')));
    await settle(tester);
    await settle(tester);
    expect(find.text('وفائِي'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the five tabs open and the last one is the settings', (
    tester,
  ) async {
    final app = await start(tester, size: const Size(390, 3600));
    // الكتب والصوتيات والمرئيات أيقونات مباشرة في آخر الرئيسية بلا عنوان ولا تصنيف.
    expect(find.text('من رحاب المسيد'), findsNothing);
    expect(find.text('الموالد النبوية'), findsOneWidget);
    expect(find.text('الكتب'), findsNothing);
    expect(find.text('صوتيات ومرئيات'), findsNothing);
    expect(find.byKey(const Key('day-pct')), findsOneWidget);
    expect(find.text('الدعاء'), findsNothing);
    for (final i in [1, 2, 3, 4, 0]) {
      await tester.tap(find.byKey(Key('nav-$i')));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: 'tab $i');
    }
    // كل ما كان في المكتبة ظاهر في الرئيسية، فلا تبويب لها ولا زر عائم.
    for (final t in [
      'دواوين شعرية',
      'الموالد النبوية',
      'وصايا',
      'سند الطريقة',
      'الدروس',
      'السماع',
      'فيديوهات',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('المكتبة'), findsNothing);
    expect(find.byIcon(Icons.settings_rounded), findsNothing);
    await tester.tap(find.byKey(const Key('nav-4')));
    await settle(tester);
    expect(find.text('الموقع'), findsOneWidget);
    expect(find.text('عن أُنْس'), findsOneWidget);
    expect(find.text('سياسة الخصوصية'), findsOneWidget);
    expect(find.text('مواعيد الأوراد والتنبيه'), findsOneWidget);
    await tester.tap(find.text('مواعيد الأوراد والتنبيه'));
    await settle(tester);
    await settle(tester);
    // موعد الورد وتنبيهه في صفحة واحدة.
    expect(find.text('الغروب قبل المغرب'), findsOneWidget);
    expect(find.text('التنبيه لكل وِرد'), findsNothing);
    expect(find.textContaining('هذه تقديرات'), findsNothing);
    // جرس لكل صف: الظهر والعصر والمغرب والعشاء معًا.
    final bell = find.byKey(const Key('bell-dhuhr'));
    expect(bell, findsOneWidget);
    // الجرس يختار: نغمة أُنْس (الأصل) أو اهتزاز فقط أو الإيقاف.
    expect(app.prefs.soundOf('dhuhr'), 'uns');
    await tester.tap(bell);
    await settle(tester);
    expect(find.text('نغمة أُنْس'), findsOneWidget);
    expect(find.text('اهتزاز فقط'), findsOneWidget);
    await tester.tap(find.text('اهتزاز فقط'));
    await settle(tester);
    expect(app.prefs.soundOf('isha'), 'vibrate');
    expect(app.prefs.reminders['isha']!.on, isTrue);
    expect(find.byIcon(Icons.vibration), findsOneWidget);
    await tester.tap(bell);
    await settle(tester);
    await tester.tap(find.text('إيقاف التنبيه'));
    await settle(tester);
    expect(find.byIcon(Icons.notifications_off_outlined), findsNWidgets(3));
    // يبقى الاختيار محفوظًا إن أعيد تشغيل الجرس.
    expect(app.prefs.soundOf('dhuhr'), 'vibrate');
    expect(tester.takeException(), isNull);
  });

  testWidgets('home services: tasks and reminders open their screens', (
    tester,
  ) async {
    // شاشة ضيقة: الأسماء الستة ظاهرة بلا تجاوز.
    await start(tester, size: const Size(320, 3000));
    await tester.tap(find.text('المهام').first);
    await settle(tester);
    await settle(tester);
    expect(find.byType(TasksScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await settle(tester);
    await tester.tap(find.text('التنبيهات'));
    await settle(tester);
    await settle(tester);
    expect(find.byType(RemindersScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home services: qibla, calendar, prayer times, mosques', (
    tester,
  ) async {
    final app = await start(tester, size: const Size(390, 3000));
    for (final t in ['القبلة', 'التقويم', 'مواقيت الصلاة', 'المساجد']) {
      expect(find.text(t), findsWidgets, reason: t);
    }
    expect(find.text('التذكير'), findsNothing);
    // المواقيت: الخمس المفروضة فقط، مع التنقل بين الأيام.
    await tester.tap(find.text('مواقيت الصلاة'));
    await settle(tester);
    await settle(tester);
    for (final k in ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء']) {
      expect(find.text(k), findsOneWidget, reason: k);
    }
    expect(find.text('الشروق'), findsNothing);
    final tomorrow = dateOnly(DateTime.now()).add(const Duration(days: 1));
    await tester.tap(find.byKey(const Key('times-next')));
    await settle(tester);
    expect(
      find.textContaining(
        '${app.num(tomorrow.day)} ${gregMonths[tomorrow.month - 1]}',
      ),
      findsOneWidget,
    );
    expect(find.text('العودة إلى اليوم'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await settle(tester);
    // التقويم وفيه محوّل التاريخ.
    await tester.tap(find.text('التقويم').last);
    await settle(tester);
    await settle(tester);
    expect(find.text('محوّل التاريخ'), findsOneWidget);
    await tester.tap(find.text('من الهجري'));
    await settle(tester);
    expect(find.byKey(const Key('conv-hy')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home leads with the wird of the time', (tester) async {
    await start(tester, size: const Size(390, 3000));
    // ورد الوقت يُفتح من دائرته في الترويسة، بلا بطاقة مكررة.
    expect(find.textContaining('وِرد الوقت'), findsNothing);
    final glow = tester
        .getTopLeft(find.byKey(const Key('current-wird-glow')))
        .dy;
    final realm = tester.getTopLeft(find.text('دواوين شعرية')).dy;
    final today = tester.getTopLeft(find.text('أوراد اليوم')).dy;
    expect(glow, lessThan(today));
    expect(today, lessThan(realm));
  });

  testWidgets('today\'s groups open to their awrad, each counted alone', (
    tester,
  ) async {
    final app = await start(tester, size: const Size(390, 3200));
    expect(find.text('أوراد الصَّباح'), findsOneWidget);
    expect(find.text('حزب الأمان'), findsNothing);
    await tester.tap(find.byKey(const Key('group-sabah')));
    await settle(tester);
    expect(find.text('حزب الأمان'), findsOneWidget);
    expect(find.text('راتب السعادة'), findsOneWidget);

    final sabah = dayCycle.firstWhere((w) => w.key == 'sabah');
    final masa = dayCycle.firstWhere((w) => w.key == 'masa');
    app.markDone(sabah.sections(app.book).first);
    expect(app.isDone(sabah.sections(app.book).first), isTrue);
    expect(app.isDone(masa.sections(app.book)[3]), isFalse);
    expect(app.groupStat(sabah).done, 1);
    expect(app.groupStat(masa).done, 0);
  });

  testWidgets('muhasaba is the last page of the duha and evening awrad', (
    tester,
  ) async {
    final app = await start(tester, size: const Size(390, 3200));
    // الكلمة المعروضة منقولة من وصية الشيخ بحروفها.
    final wasaya = File('assets/data/wasaya.json').readAsStringSync();
    for (final key in ['duha', 'masa']) {
      final w = dayCycle.firstWhere((w) => w.key == key);
      final e = w.closing!;
      expect(e.label, 'محاسبة النفس');
      expect(wasaya, contains(e.quote!.$1));
      // والبيت بحروفه من ديوان «شرب الكاس».
      final diwan = File('assets/data/diwan_sharb.json').readAsStringSync();
      expect(diwan, contains(e.verse!.$1));
      expect(diwan, contains(e.verse!.$2));
      final secs = w.sections(app.book);
      for (final s in secs.take(secs.length - 1)) {
        app.markDone(s);
      }
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      // آخر قسم: «التالي» يقود إلى محاسبة النفس.
      final page = groupPage(app, w)!;
      nav.push(MaterialPageRoute<void>(builder: (_) => page));
      await settle(tester);
      await settle(tester);
      app.markDone(secs.last);
      await settle(tester);
      expect(app.cyclePct(w), lessThan(1));
      final next = find.text('التالي: محاسبة النفس');
      await tester.ensureVisible(next);
      await settle(tester);
      await tester.tap(next);
      await settle(tester);
      await settle(tester);
      expect(find.byType(ClosingEntryScreen), findsOneWidget);
      final button = find.text('أتممتُ هذا الورد');
      await tester.tap(button);
      await settle(tester);
      expect(app.entryDone(w, e), isTrue);
      expect(app.cyclePct(w), 1);
      expect(find.textContaining('اكتملت ${w.title}'), findsOneWidget);
      // ضغطة ثانية لا ترفع العلامة.
      await tester.tap(find.text('تمّ هذا الورد اليوم'));
      await settle(tester);
      expect(app.entryDone(w, e), isTrue);
      expect(tester.takeException(), isNull);
      nav.pop();
      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
      // وإن لم يبق إلا هي فتحتها الدائرة مباشرة.
      app.toggleEntry(w, e);
      expect(groupPage(app, w), isA<ClosingEntryScreen>());
      app.toggleEntry(w, e);
    }
    // وردٌ من غيرهما لا صفحة ختامية له.
    expect(dayCycle.first.closing, isNull);
    expect(dayCycle.firstWhere((w) => w.key == 'sahar').closing, isNull);
  });

  testWidgets('the wird of the time glows until it is done', (tester) async {
    await start(tester);
    expect(find.byKey(const Key('current-wird-glow')), findsOneWidget);
  });

  testWidgets('empty sections stay visible and say coming soon', (
    tester,
  ) async {
    final app = await start(tester, size: const Size(390, 3000));
    app.content = Content.parse('{}');
    app.updatePrefs((_) {});
    await settle(tester);
    expect(find.text('السماع'), findsOneWidget);
    expect(find.text('فيديوهات'), findsOneWidget);
    await tester.tap(find.text('السماع'));
    await settle(tester);
    expect(find.text('قريبًا بإذن الله'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    app.content = Content.parse(
      '{"sama":[{"title":"قصيدة","kind":"inshad","type":"audio",'
      '"url":"https://example.com/a.mp3"}]}',
    );
    app.updatePrefs((_) {});
    await settle(tester);
    await tester.tap(find.text('السماع'));
    await settle(tester);
    await settle(tester);
    expect(find.text('قوائم التشغيل'), findsOneWidget);
    expect(find.text('المفضلة فقط'), findsNothing);
    await tester.tap(find.byTooltip('المفضلة'));
    await settle(tester);
    expect(find.text('المفضلة فقط'), findsOneWidget);
    for (final k in ['مديح', 'قصائد', 'ذكر']) {
      await tester.tap(find.text(k));
      await settle(tester);
      expect(find.text('قصيدة'), findsNothing, reason: k);
    }
    await tester.tap(find.text('إنشاد'));
    await settle(tester);
    expect(find.text('قصيدة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the book poems and prayers sit with the awrad', (tester) async {
    await start(tester, size: const Size(390, 2400));
    expect(find.text('منظومات وأدعية'), findsNothing);
    await tester.tap(find.byKey(const Key('nav-1')));
    await settle(tester);
    await tester.tap(find.text('منظومات وأدعية'));
    await settle(tester);
    await settle(tester);
    expect(find.text('السينية'), findsOneWidget);
    expect(find.text('التوسل السماني'), findsOneWidget);
  });

  testWidgets('awrad categories lead to their awrad', (tester) async {
    await start(tester);
    await tester.tap(find.byKey(const Key('nav-1')));
    await settle(tester);
    for (final c in wirdCategories.take(3)) {
      expect(find.text(c.title), findsOneWidget);
    }
    await tester.tap(find.text('أوراد السَّحَر'));
    await settle(tester);
    await settle(tester);
    expect(find.text('الميمية'), findsOneWidget);
    expect(find.text('الذكر والدعاء'), findsOneWidget);
    expect(find.text('نصه لم يُضف بعد'), findsNothing);
  });

  testWidgets('morning awrad open as read in the morning, counted alone', (
    tester,
  ) async {
    final app = await start(tester, size: const Size(390, 1600));
    await tester.tap(find.byKey(const Key('nav-1')));
    await settle(tester);
    await tester.tap(find.text('أوراد الصباح'));
    await settle(tester);
    await settle(tester);
    expect(find.text('المسبعات'), findsOneWidget);
    await tester.tap(find.text('راتب السعادة'));
    await settle(tester);
    await settle(tester);
    final r = tester.widget<ReaderScreen>(find.byType(ReaderScreen).last);
    expect(r.group?.key, 'sabah');
    expect(r.section.progressKey, 'sabah/ratib_saada');
    app.markDone(r.section);
    WirdEntry ratib(String cat) => wirdCategories
        .firstWhere((c) => c.title == cat)
        .entries
        .firstWhere((e) => e.label == 'راتب السعادة');
    expect(entryPct(app, ratib('أوراد الصباح'), app.dayKey()), 1);
    expect(entryPct(app, ratib('أوراد المساء'), app.dayKey()), 0);
  });

  testWidgets('subha: one tap counts once, jard runs and stops at the goal', (
    tester,
  ) async {
    final app = await start(tester);
    await tester.tap(find.byKey(const Key('nav-2')));
    await settle(tester);
    final bead = find.byKey(const Key('subha-bead'));
    await tester.tap(bead);
    await tester.tap(bead);
    await settle(tester);
    expect(app.subhaCount(0), 2);

    app.updateSubha((s) {
      s.jard[0] = true;
      s.wirdOn[0] = true;
      s.wird[0] = 6;
    });
    await settle(tester);
    await tester.tap(bead);
    await tester.pump(jardInterval * 2 + const Duration(milliseconds: 10));
    expect(app.subhaCount(0), 4);
    await tester.pump(const Duration(seconds: 5));
    expect(app.subhaCount(0), 6);
    // ألف عدّة في الدقيقة.
    expect(
      (const Duration(minutes: 1).inMilliseconds / jardInterval.inMilliseconds)
          .round(),
      1000,
    );
    expect(find.text('اكتمل وردك'), findsOneWidget);

    // كل صيغة تحتفظ بعدّها.
    await tester.tap(find.text('الحسبلة'));
    await settle(tester);
    expect(app.subhaCount(app.subha.phrase), 0);
    await tester.tap(find.text('الصلاة الكمالية'));
    await settle(tester);
    expect(app.subhaCount(0), 6);
  });

  testWidgets('jard stops when leaving the subha tab', (tester) async {
    final app = await start(tester);
    await tester.tap(find.byKey(const Key('nav-2')));
    await settle(tester);
    app.updateSubha((s) => s.jard[0] = true);
    await settle(tester);
    await tester.tap(find.byKey(const Key('subha-bead')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(const Key('nav-4')));
    await settle(tester);
    final n = app.subhaCount(0);
    await tester.pump(const Duration(seconds: 3));
    expect(app.subhaCount(0), n);
    await tester.tap(find.byKey(const Key('nav-1')));
    await settle(tester);
    await tester.tap(find.text('أوراد المساء'));
    await settle(tester);
    expect(find.text('راتب السعادة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('screens fit a small phone', (tester) async {
    await start(tester, size: const Size(320, 568));
    for (final i in [1, 2, 3, 4, 0]) {
      await tester.tap(find.byKey(Key('nav-$i')));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: 'tab $i');
    }
  });

  testWidgets('home shows a renewing text with its source', (tester) async {
    await start(tester, size: const Size(390, 3200));
    for (var i = 0; i < 10 && find.byType(NususCard).evaluate().isEmpty; i++) {
      await settle(tester);
    }
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    List<String> shown() => [
      for (final t in tester.widgetList<Text>(
        find.descendant(
          of: find.byType(NususCard),
          matching: find.byType(Text),
        ),
      ))
        t.data ?? '',
    ];
    final before = shown();
    expect(
      before.any(
        (s) => RegExp('^(سورة|رواه|رشفات المدام|شرب الكاس)').hasMatch(s),
      ),
      isTrue,
    );
    await tester.pump(const Duration(minutes: 1, seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
    expect(shown(), isNot(equals(before)));
  });

  testWidgets('the home text changes by itself every minute', (tester) async {
    await start(tester, size: const Size(390, 3200));
    for (var i = 0; i < 10 && find.byType(NususCard).evaluate().isEmpty; i++) {
      await settle(tester);
    }
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    List<String> shown() => [
      for (final t in tester.widgetList<Text>(
        find.descendant(
          of: find.byType(NususCard),
          matching: find.byType(Text),
        ),
      ))
        t.data ?? t.textSpan?.toPlainText() ?? '',
    ];
    // لا علامة تجديد على البطاقة: التبديل تلقائي.
    expect(
      find.descendant(
        of: find.byType(NususCard),
        matching: find.byIcon(Icons.autorenew_rounded),
      ),
      findsNothing,
    );
    final first = shown();
    await tester.pump(const Duration(seconds: 50));
    await tester.pump(const Duration(milliseconds: 400));
    expect(shown(), equals(first), reason: 'قبل انقضاء دقيقة');
    await tester.pump(const Duration(seconds: 11));
    await tester.pump(const Duration(milliseconds: 400));
    expect(shown(), isNot(equals(first)), reason: 'بعد دقيقة');
  });

  testWidgets('the library holds the wasaya instead of the book front matter', (
    tester,
  ) async {
    final app = await start(tester, size: const Size(390, 2400));
    expect(app.wasaya.length, 6);
    expect(
      app.wasaya
          .take(5)
          .every((w) => w.sheikh == 'الشيخ قريب الله ابن أبي صالح الطيبي'),
      isTrue,
    );
    expect(
      app.wasaya
          .skip(5)
          .every((w) => w.sheikh == 'البروفيسور الشيخ الفاتح الحبر'),
      isTrue,
    );
    await tester.tap(find.byKey(const Key('nav-0')));
    await settle(tester);
    expect(find.text('المقدمة'), findsNothing);
    expect(find.text('الخاتِمةُ'), findsNothing);
    await tester.tap(find.text('وصايا'));
    await settle(tester);
    await settle(tester);
    expect(find.text('البروفيسور الشيخ الفاتح الحبر'), findsOneWidget);
    expect(find.text('مقدمة كتاب مختصر مجموع الأوراد'), findsNothing);
    await tester.tap(find.text('أيها المريد'));
    await settle(tester);
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('about shows the sheikh\'s introduction about the app', (
    tester,
  ) async {
    final app = await start(tester, size: const Size(390, 2400));
    await tester.tap(find.byKey(const Key('nav-4')));
    await settle(tester);
    await settle(tester);
    await tester.tap(find.text('عن أُنْس'));
    await settle(tester);
    await settle(tester);
    expect(find.byKey(const Key('about-watermark')), findsOneWidget);
    expect(
      find.textContaining('فِي إِصْدَارِ هَذَا التَّطْبِيقِ'),
      findsOneWidget,
    );
    expect(
      find.textContaining('(الْمَجْمُوعِ الْمُبَارَكِ لِلْأَوْرَادِ)'),
      findsNothing,
    );
    expect(app.aboutBody.contains('هَذَا الْكِتَابِ'), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the letter of Shaykh Qarib Allah reads with its conclusion', (
    tester,
  ) async {
    final app = await start(tester, size: const Size(390, 2400));
    await tester.tap(find.text('وصايا'));
    await settle(tester);
    await settle(tester);
    await tester.tap(find.text('رسالة فريدة'));
    await settle(tester);
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('خاتمة'),
      600,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
    expect(app.wasaya.first.body, contains('قريب الله أبا صالح'));
  });

  test('the published content file parses and repeats no bundled text', () {
    final c = Content.parse(File('content/content.json').readAsStringSync());
    expect(c.wasaya.single.id, 'qarib-1');
  });

  test('more wasaya can be published, each under its sheikh', () {
    final c = Content.parse(
      '{"wasaya":[{"sheikh":"الشيخ س","title":"أ","body":"ب"},'
      '{"title":"بلا نسبة","body":"ب"}]}',
    );
    expect(c.wasaya.single.sheikh, 'الشيخ س');
  });

  test('every surah file matches the index', () async {
    final index = QuranIndex.parse(
      File('assets/data/surahs.json').readAsStringSync(),
    );
    expect(index.surahs.length, 114);
    expect(index.surahs.fold<int>(0, (a, s) => a + s.ayat), 6236);
    for (final s in index.surahs) {
      final bytes = File('content/quran/${s.fileName}').readAsBytesSync();
      expect(QuranStore.verify(s, bytes), isNotNull, reason: s.name);
    }
  });

  test(
    'a surah is kept after download and an altered file is refused',
    () async {
      final index = QuranIndex.parse(
        File('assets/data/surahs.json').readAsStringSync(),
      );
      final s = index.surahs[111];
      final good = File('content/quran/${s.fileName}').readAsBytesSync();
      var calls = 0;
      final cache = MemoryQuranCache();
      final store = QuranStore(
        cache: cache,
        fetch: (_) async {
          calls++;
          return good;
        },
      );
      expect((await store.load(s)).length, 4);
      expect((await store.load(s)).length, 4);
      expect(calls, 1);
      final bad = QuranStore(
        cache: MemoryQuranCache(),
        fetch: (_) async => [...good, 32],
      );
      await expectLater(bad.load(s), throwsA(isA<QuranUnavailable>()));
      expect(await bad.saved(), isEmpty);
    },
  );

  test('a surah still downloads before the repository is renamed', () async {
    final index = QuranIndex.parse(
      File('assets/data/surahs.json').readAsStringSync(),
    );
    final s = index.surahs[111];
    final asked = <String>[];
    final store = QuranStore(
      cache: MemoryQuranCache(),
      fetch: (url) async {
        asked.add(url.pathSegments[1]);
        return url.pathSegments[1] == 'Uns-app'
            ? File('content/quran/${s.fileName}').readAsBytesSync()
            : null;
      },
    );
    expect((await store.load(s)).length, 4);
    expect(asked, ['Ons-app', 'Uns-app']);
  });

  testWidgets('a surah is downloaded only when opened', (tester) async {
    final app = await start(tester);
    await tester.tap(find.byKey(const Key('nav-3')));
    await settle(tester);
    expect(find.text('سورة الفاتحة'), findsOneWidget);
    expect(await app.quran.saved(), isEmpty);
    await tester.tap(find.text('سورة الفاتحة'));
    await settle(tester);
    await settle(tester);
    expect(await app.quran.saved(), {1});
    expect(find.textContaining('ٱلۡحَمۡدُ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tasabih: done on Monday hides it that Thursday', (
    tester,
  ) async {
    final app = await start(tester);
    final isha = dayCycle.firstWhere((w) => w.key == 'isha');
    final e = isha.entries.firstWhere((e) => e.label == 'صلاة التسابيح');
    final sec = app.book.sections.firstWhere((s) => s.id == 'salat_tasabih');
    bool shown(DateTime d) => isha.entriesOn(d).contains(e);
    final thu = DateTime(2026, 12, 24);
    expect(shown(thu), isTrue);
    app.progressOf(sec, app.dayKey(DateTime(2026, 12, 21))).done = true;
    expect(shown(thu), isFalse);
    expect(shown(DateTime(2026, 12, 31)), isTrue); // الخميس التالي
  });

  testWidgets('samman mawlid opens as text with its refrain', (tester) async {
    await start(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    await tester.runAsync(() => openMawlid(nav.context, 'samman'));
    await settle(tester);
    expect(find.byType(MawlidReader), findsOneWidget);
    expect(find.text('مولد السمان'), findsOneWidget);
    expect(find.textContaining('وَهَيَّمَ هُودَا'), findsNWidgets(14));
    expect(find.text('هنا محل القيام'), findsOneWidget);
  });

  testWidgets('wafa: month averages weeks and skips days before first use', (
    tester,
  ) async {
    final app = await start(tester);
    final now = DateTime.now();
    String day(int ago) =>
        app.dayKey(DateTime(now.year, now.month, now.day - ago));
    // عشرة أيام استخدام، في كل يوم منها مئة تسبيحة.
    for (var i = 0; i < 10; i++) {
      app.subha.setCount(0, day(i), subhaDefaultGoal);
    }
    expect(app.firstUsedDay, day(9));
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: WafaScreen()),
          ),
        );
    await settle(tester);
    await settle(tester);
    expect(find.text('آخر ٧ أيام'), findsOneWidget);
    await tester.tap(find.byKey(const Key('wafa-month')));
    await settle(tester);
    expect(find.text('آخر ٤ أسابيع'), findsOneWidget);
    // الأيام السابقة لأول استخدام لا تُنقص النسبة.
    expect(find.text('١٠٠٪'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('subha log keeps four weeks for wafa', () {
    final s = SubhaState();
    for (var i = 1; i <= 40; i++) {
      s.setCount(0, 'd${i.toString().padLeft(2, '0')}', 1);
    }
    expect(s.log.length, historyDays);
    expect(s.log.containsKey('d40'), isTrue);
  });
}
