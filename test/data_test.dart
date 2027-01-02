import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ons/data/models.dart';
import 'package:ons/screens/diwan.dart';
import 'package:ons/services/times.dart';
import 'package:ons/state/prefs.dart';

void main() {
  test('hijri to gregorian converter round-trips with the adjustment', () {
    expect(gregOfHijri(1448, 7, 7, 0), DateTime(2026, 12, 16));
    for (final adj in [-2, -1, 0, 1, 2]) {
      for (var d = DateTime(1940, 1, 1);
          d.isBefore(DateTime(2076));
          d = d.add(const Duration(days: 97))) {
        final h = hijriOf(d, adj);
        expect(gregOfHijri(h.y, h.m, h.d, adj), d, reason: '$d $adj');
      }
    }
  });

  final book = AwradBook.fromJson(
    jsonDecode(File('assets/data/awrad.min.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('السحر يبدأ بالاستغفار، وما قبل الصبح بسنة الفجر', () {
    Section of(String id) => book.sections.firstWhere((s) => s.id == id);
    final first = of('wird_sahar').items.first.parts.first;
    expect(first.isNote, isFalse);
    expect(first.count, 100);
    final subh = of('awrad_qabl_subh').items;
    expect(subh.first.heading, 'ركعتان بنية سنة الفجر');
    expect(subh[1].parts.single.text, contains('الغزالي'));
  });

  test('اللاهوتية في الصلوات الطيبية نصها نص أوراد الصلوات الخمس', () {
    String text(String id) => book.sections
        .firstWhere((s) => s.id == id)
        .items
        .firstWhere((i) => i.parts.any((p) => p.text.contains('لَاهُوتِ الْوِصَالِ')))
        .parts
        .map((p) => '${p.text}|${p.count}')
        .join('\n');
    final own = text('sigha_lahutiyya');
    expect(own, contains('كَمَا تُحِبُّ أَن يُصَلَّى وَيُسَلَّمَ عَلَيْهِ'));
    for (final p in ['dhuhr', 'asr', 'maghrib', 'isha', 'subh']) {
      expect(text('awrad_$p'), own, reason: p);
    }
  });

  test('awrad loads with all sections and slots', () {
    expect(book.sections.length, 50);
    expect(book.slots.length, 10);
    // «ما بين العشائين» و«الصلاة على النبي ﷺ» أوقات من التطبيق لا من الكتاب.
    for (final s in slotOrder.where((s) => !extraSlotNames.containsKey(s))) {
      expect(book.bySlot(s), isNotEmpty, reason: s);
    }
  });

  test('al-jaysh al-mansur and tahlil are complete', () {
    final j = book.sections.firstWhere((s) => s.id == 'jaysh_mansur');
    final verses = [for (final it in j.items) ...it.verses];
    expect(verses.length, 164);
    expect(verses.every((v) => v.halves.length == 2), isTrue);
    expect(verses.last.halves.first, contains('والحمد'));
    expect(book.bySlot('sahar').map((s) => s.id), contains('tahlil'));
  });

  test('the siniyya is the poem only and ranged counts use the upper bound', () {
    final poem = book.sections.firstWhere((s) => s.id == 'siniyya');
    expect(poem.items.single.verses, isNotEmpty);
    expect(poem.counters, isEmpty);
    // الذكر والدعاء بعدها مباشرة، ونصه نص التهليل.
    expect(book.sections[poem.index + 1].id, 'dhikr_dua');
    for (final id in ['dhikr_dua', 'tahlil']) {
      expect(
        book.sections
            .firstWhere((s) => s.id == id)
            .counters
            .map((c) => c.target)
            .take(7),
        [3000, 1000, 300, 300, 300, 300, 300],
        reason: id,
      );
    }
    final t = book.sections.firstWhere((s) => s.id == 'tahlil');
    expect(t.items.first.parts.first.text, contains('يشرعون'));
    expect(t.items.last.parts.last.text, contains('يشاؤون'));
  });

  test('repeat spans are inside their text', () {
    var n = 0;
    for (final s in book.sections) {
      for (final it in s.items) {
        for (final p in it.parts) {
          if (p.repeatSpan != null) {
            n++;
            expect(
              p.repeatSpan![0] >= 0 && p.repeatSpan![1] <= p.text.length,
              isTrue,
            );
          }
        }
      }
    }
    expect(n, 32);

    // راتب السعادة: التكرار للتسبيح وحده لا للمقطع كله (تصحيح المستخدم).
    final p = book.sections
        .firstWhere((s) => s.id == 'ratib_saada')
        .items
        .expand((it) => it.parts)
        .firstWhere((p) => p.text.startsWith('لَا إِلَٰهَ'));
    expect(p.count, 3);
    expect(
      p.text.substring(p.repeatSpan![0], p.repeatSpan![1]),
      'سُبْحَانَ اللَّهِ مَا أَعْظَمَ اللَّهِ',
    );
  });

  test('slot times are ordered for Khartoum', () {
    final t = TimesService(Prefs()).forDay(DateTime(2026, 12, 2));
    var prev = t.slots['sahar']!;
    for (final k in slotOrder.skip(1)) {
      expect(t.slots[k]!.isAfter(prev), isTrue, reason: k);
      prev = t.slots[k]!;
    }
  });

  test('the morning awrad start before sunrise in every city and season', () {
    for (final city in cities) {
      for (var month = 1; month <= 12; month++) {
        final p = Prefs(offsets: {'sabah': 90});
        useCity(p, city);
        final d = TimesService(p).forDay(DateTime(2026, month, 21));
        final why = '${city.id} $month';
        expect(d.slots['sabah']!.isAfter(d.slots['subh']!), isTrue, reason: why);
        expect(
          d.slots['sabah']!.isBefore(d.prayers['sunrise']!),
          isTrue,
          reason: why,
        );
      }
    }
  });

  test('a prayer wird is current from the adhan until the next wird', () {
    final ts = TimesService(Prefs());
    final d = ts.forDay(DateTime(2026, 12, 2));
    const m = Duration(minutes: 1);
    expect(d.startOf('dhuhr'), d.prayers['dhuhr']);
    expect(d.startOf('ghurub'), d.slots['ghurub']);
    expect(ts.currentSlot(d.prayers['dhuhr']!.subtract(m)), 'duha');
    expect(ts.currentSlot(d.prayers['dhuhr']!.add(m)), 'dhuhr');
    expect(ts.currentSlot(d.prayers['asr']!.subtract(m)), 'dhuhr');
    expect(ts.currentSlot(d.prayers['fajr']!.add(m)), 'qabl_subh');
    expect(ts.currentSlot(d.slots['subh']!.add(m)), 'subh');
  });

  test('offsets are configurable', () {
    final p = Prefs();
    final a = TimesService(p).forDay(DateTime(2026, 12, 2)).slots['ghurub']!;
    p.offsets['ghurub'] = 45;
    final b = TimesService(p).forDay(DateTime(2026, 12, 2)).slots['ghurub']!;
    expect(a.difference(b).inMinutes, 15);
  });

  test('hijri date', () {
    final h = hijriOf(DateTime(2026, 12, 2), 0);
    expect(h.y, 1448);
  });

  test('diwan normalization', () {
    expect(normalizeAr('إِلَى الذَّاتِ سِيرِى'), 'الي الذات سيري');
  });

  test('diwan json parses incl. strophic verses', () {
    final j =
        jsonDecode(File('assets/data/diwan.json').readAsStringSync()) as Map;
    var strophic = 0;
    for (final p in j['poems'] as List) {
      for (final v in p['verses'] as List) {
        final d = DVerse.fromJson(v as Map);
        expect(
          d.segs.join().trim(),
          isNotEmpty,
          reason: '${p['id']} ${v['n']}',
        );
        if (d.strophic) strophic++;
      }
    }
    expect(strophic, greaterThan(0));
  });

  test('sheikh names are written in full with their title', () {
    expect(fullName('أحمد الدردير'), 'الشيخ أحمد الدردير');
    expect(fullName('قريب الله'), 'الشيخ قريب الله');
    expect(fullName('الشيخ أحمد الطيب'), 'الشيخ أحمد الطيب بن البشير');
    expect(fullName('الإمام النووي'), 'الإمام النووي');
  });

  test('the whole «بسم الله الإله الخالق» wird is one block said 3 times', () {
    final j =
        jsonDecode(File('assets/data/awrad.min.json').readAsStringSync())
            as Map;
    var found = 0;
    for (final s in j['sections'] as List) {
      for (final it in s['items'] as List) {
        final parts = (it['p'] as List?) ?? const [];
        if (parts.isEmpty) continue;
        final first = parts.first as Map;
        if (!(first['x'] as String? ?? '').contains('الْإِلَهِ الْخَالِقِ')) {
          continue;
        }
        found++;
        expect(parts.length, 1);
        expect(first['c'], 3);
        expect(first['x'], endsWith('وَعَلَى آلِهِ وَصَحْبِهِ وَسَلَّمْ'));
      }
    }
    expect(found, 2);
  });

  test('the closing tahlil of every prayer counts 10 (3 drawn out, then 7)', () {
    final j =
        jsonDecode(File('assets/data/awrad.min.json').readAsStringSync())
            as Map;
    final slots = <String>[];
    for (final s in j['sections'] as List) {
      for (final it in s['items'] as List) {
        for (final p in (it['p'] as List?) ?? const []) {
          if ((p['raw'] as String? ?? '').contains('ثمّ يُكرّرها سبعًا')) {
            expect(p['c'], 10, reason: s['title'] as String);
            slots.add(s['slot'] as String);
          }
        }
      }
    }
    expect(slots, ['dhuhr', 'asr', 'maghrib', 'isha', 'subh']);
  });

  test('«فاعلم أنه لا إله إلا الله» in راتب السعادة counts 13 (3 then 10)', () {
    final j =
        jsonDecode(File('assets/data/awrad.min.json').readAsStringSync())
            as Map;
    var found = 0;
    for (final s in j['sections'] as List) {
      for (final it in s['items'] as List) {
        for (final p in (it['p'] as List?) ?? const []) {
          if ((p['raw'] as String? ?? '').contains('ثم يكررها عشرًا')) {
            expect(p['c'], 13);
            found++;
          }
        }
      }
    }
    expect(found, 1);
  });

  test('صلاة النقطة reads «وَالسِّرِّ الظَّاهِرِ الْمُكْتَتَمِ»', () {
    final t = File('assets/data/awrad.min.json').readAsStringSync();
    expect(t.contains('الْمُكَتَّمِ'), isFalse);
    expect('وَالسِّرِّ الظَّاهِرِ الْمُكْتَتَمِ'.allMatches(t).length, 2);
  });
}
