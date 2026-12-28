import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ons/data/day_cycle.dart';
import 'package:ons/data/fasting.dart';
import 'package:ons/data/models.dart';

void main() {
  final book = AwradBook.fromJson(
    jsonDecode(File('assets/data/awrad.min.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('eleven groups: the strip starts at dhuhr, the list at sahar', () {
    expect(dayCycle.length, 11);
    expect(dayCycle.first.key, 'dhuhr');
    expect(dayList.first.key, 'sahar');
    expect(dayList.last.key, 'nabi');
    expect(dayList.toSet(), dayCycle.toSet());
    for (final w in dayCycle) {
      // الخميس: فيه صلاة التسابيح مع ورد العشاء.
      final thu = DateTime(2026, 12, 24);
      expect(w.sections(book, thu).length, w.ids.length, reason: w.key);
    }
  });

  test('ratib al-sa\'ada runs from the Fatiha to the dhikr', () {
    final bayn = dayCycle.firstWhere((w) => w.key == 'bayn');
    final ratib = bayn.entries.firstWhere((e) => e.label == 'راتب السعادة');
    expect(ratib.ids.first, 'ratib_saada');
    expect(ratib.ids.sublist(ratib.ids.length - 2), ['siniyya', 'dhikr_dua']);
    final nabi = dayCycle.firstWhere((w) => w.key == 'nabi');
    expect(nabi.entries[1].ids.length, 8);
  });

  test('the dhikr after the dawran is read in the morning only', () {
    List<int> counts(String group) => [
      for (final c in scopedSection(book, 'dhikr_dua', group)!.counters)
        c.target,
    ];
    expect(counts('sabah'), containsAllInOrder([450, 100, 100, 11]));
    expect(counts('bayn'), isNot(contains(450)));
    expect(counts('bayn'), isNot(contains(11)));
    final plain = book.sections.firstWhere((s) => s.id == 'dhikr_dua');
    expect(plain.counters.length, counts('bayn').length);
  });

  test('a wird read twice a day is kept apart for each group', () {
    expect(
      repeatedIds,
      containsAll([
        'musabbaat_khadriyya',
        'hizb_aman',
        'ratib_saada',
        'dua_wa_salawat_mathura',
      ]),
    );
    final sabah = dayCycle.firstWhere((w) => w.key == 'sabah');
    final masa = dayCycle.firstWhere((w) => w.key == 'masa');
    final a = sabah.sections(book).first, b = masa.sections(book)[3];
    expect(a.id, b.id);
    expect(a.progressKey, isNot(b.progressKey));
    expect(
      dayCycle
          .firstWhere((w) => w.key == 'dhuhr')
          .sections(book)
          .first
          .progressKey,
      'awrad_dhuhr',
    );
  });

  test('the wird whose time has come; the open one follows when done', () {
    expect(currentCycleWird('maghrib', (_) => false).key, 'maghrib');
    expect(currentCycleWird('bayn', (_) => false).key, 'bayn');
    expect(currentCycleWird('isha', (_) => false).key, 'isha');
    expect(currentCycleWird('isha', (w) => w.key == 'isha').key, 'nabi');
    expect(currentCycleWird('subh', (_) => false).key, 'subh');
    expect(currentCycleWird('sabah', (_) => false).key, 'sabah');
    expect(currentCycleWird('ishraq', (_) => false).key, 'duha');
    expect(currentCycleWird('duha', (_) => false).key, 'duha');
  });

  test('day-specific awrad show only on their day', () {
    final maghrib = dayCycle.firstWhere((w) => w.key == 'maghrib');
    final thu = DateTime(2026, 12, 17), fri = DateTime(2026, 12, 18);
    expect(
      maghrib.entriesOn(thu).map((e) => e.label),
      contains('المولد البرزنجي'),
    );
    expect(
      maghrib.entriesOn(fri).map((e) => e.label),
      isNot(contains('المولد البرزنجي')),
    );
    for (final k in ['duha', 'masa']) {
      final w = dayCycle.firstWhere((w) => w.key == k);
      expect(w.entriesOn(fri).last.label, 'محاسبة النفس');
      expect(w.entriesOn(fri).last.manual, isTrue);
    }
  });

  test('نوافل المغرب بعد ورده كل يوم، ولا تدخل في اكتماله ولا في التقويم', () {
    final maghrib = dayCycle.firstWhere((w) => w.key == 'maghrib');
    final tue = DateTime(2026, 12, 29);
    final l = maghrib.entriesOn(tue);
    expect(l.map((e) => e.label), ['ورد المغرب', 'نوافل ما بعد المغرب']);
    expect(l.last.extra, isTrue);
    expect(specialOn(tue).join(), isNot(contains('نوافل')));
  });

  test('نوافل السَّحَر قبل ورده، ولا تدخل في اكتماله', () {
    final sahar = dayCycle.firstWhere((w) => w.key == 'sahar');
    final l = sahar.entriesOn(DateTime(2026, 12, 29));
    final i = l.indexWhere((e) => e.label == 'نوافل السَّحَر');
    expect(l[i].extra, isTrue);
    expect(l[i + 1].label, 'ورد السَّحَر');
  });

  test('«الذكر والدعاء» آخر أوراد السَّحَر، ومعرّفه باقٍ لحفظ التقدم', () {
    final e = dayCycle.firstWhere((w) => w.key == 'sahar').entries.last;
    expect(e.label, 'الذكر والدعاء');
    expect(e.ids, ['tahlil']);
    String title(String id) =>
        book.sections.firstWhere((s) => s.id == id).title;
    expect(title('tahlil'), title('dhikr_dua'));
  });

  test('أوراد الصباح قبل الشروق، وأوراد الضحى بعده', () {
    final sabah = dayCycle.firstWhere((w) => w.key == 'sabah');
    expect(sabah.entries.map((e) => e.label), [
      'المسبعات',
      'حزب الأمان',
      'راتب السعادة',
    ]);
    expect(dayList.indexOf(sabah) + 1, dayList.indexWhere((w) => w.key == 'duha'));
    expect(dayList.length, dayCycle.length);
  });

  test('نوافل الإشراق والضحى في مواضعها من أوراد الضحى', () {
    final duha = dayCycle.firstWhere((w) => w.key == 'duha');
    final l = duha.entriesOn(DateTime(2026, 12, 29));
    final i = l.indexWhere((e) => e.label == 'نافلة الإشراق');
    expect(l.skip(i).take(4).map((e) => (e.label, e.extra)), [
      ('نافلة الإشراق', true),
      ('الإشراق', false),
      ('نوافل الضحى', true),
      ('الضحى', false),
    ]);
  });

  test('تسابيح: مساء الخميس فقط ضمن العشاء، إن لم تُصلَّ في أسبوعها', () {
    CycleWird.doneEarlier = null;
    final sat = DateTime(2026, 12, 19), thu = DateTime(2026, 12, 24);
    List<String> on(DateTime d) => [
      for (final w in dayCycle)
        for (final e in w.entriesOn(d))
          if (e.label == 'صلاة التسابيح') w.key,
    ];
    for (var i = 0; i < 7; i++) {
      final d = DateTime(2026, 12, 19 + i);
      expect(on(d), d == thu ? ['isha'] : isEmpty, reason: '$d');
    }
    final isha = dayCycle.firstWhere((w) => w.key == 'isha');
    final e = isha.entries.last;
    // إضافية لا تُحسب في إتمام ورد العشاء.
    expect(e.extra, isTrue);
    expect(e.when!.weekStartOf(DateTime(2026, 12, 25)), sat);
    expect(e.when!.weekStartOf(sat), sat);
    CycleWird.doneEarlier = (x, d) => true;
    expect(on(thu), isEmpty);
    CycleWird.doneEarlier = null;
  });

  test('fasting and mawlid show in their days and the calendar list', () {
    fastingAdjust = 0;
    final sahar = dayCycle.firstWhere((w) => w.key == 'sahar');
    final mon = DateTime(2026, 12, 21);
    // أول ثلاثاء ليس فيه صيام (قد يوافق الأيام البيض).
    var tue = DateTime(2026, 12, 22);
    while (sunnahFast(tue, 0) != null) {
      tue = tue.add(const Duration(days: 7));
    }
    expect(sahar.entriesOn(mon).any((e) => e.when?.fast == true), isTrue);
    expect(sahar.entriesOn(tue).any((e) => e.when?.fast == true), isFalse);
    expect(specialOn(mon), contains('صيام الاثنين'));
    expect(specialOn(DateTime(2026, 12, 17)), contains('صيام الخميس'));
    expect(
      specialOn(DateTime(2026, 12, 17)).join(),
      contains('المولد البرزنجي'),
    );
    expect(specialOn(tue), isEmpty);
    // الأسبوعي (التسابيح) لا يُعدّ يومًا خاصًا في التقويم.
    expect(
      specialOn(DateTime(2026, 12, 19)).join(),
      isNot(contains('التسابيح')),
    );
  });
}
