import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ons/data/nusus.dart';
import 'package:ons/services/times.dart';

void main() {
  final lib = NususLibrary.parse(
    File('assets/data/nusus.json').readAsStringSync(),
  );

  NassMoment at(
    String slot,
    HDate today, {
    HDate? tomorrow,
    bool afterMaghrib = false,
    bool beforeFajr = false,
    int weekday = DateTime.monday,
  }) => NassMoment(
    slot: slot,
    today: today,
    tomorrow: tomorrow ?? HDate(today.d + 1, today.m, today.y),
    afterMaghrib: afterMaghrib,
    beforeFajr: beforeFajr,
    weekday: weekday,
  );

  test('every slot has texts', () {
    for (final s in slotOrder) {
      final groups = lib.slotAt(at(nususSlot(s), const HDate(5, 6, 1448)));
      expect(groups, isNotEmpty, reason: s);
    }
  });

  test('ordinary day shows the current slot or general texts', () {
    final t = at('sahar', const HDate(5, 6, 1448));
    for (var n = 0; n < 40; n++) {
      final p = lib.pick(t, n)!;
      expect(p.group.slots.contains('sahar') || p.group.any, isTrue);
    }
    // نصان من الوقت ثم نص عام
    final ids = [for (var n = 0; n < 9; n++) lib.pick(t, n)!.group.id];
    expect(ids.where((id) => id == 'sahar').length, 6);
    // كل نصوص الوقت تظهر
    final seen = {for (var n = 0; n < 60; n++) lib.pick(t, n)!.nass.id};
    for (final n in lib.groups.firstWhere((g) => g.id == 'sahar').items) {
      expect(seen, contains(n.id));
    }
  });

  test('night occasion starts at maghrib of the day before', () {
    final eve = at(
      'maghrib',
      const HDate(26, 7, 1448),
      tomorrow: const HDate(27, 7, 1448),
      afterMaghrib: true,
    );
    expect(lib.pick(eve, 3)!.group.id, 'isra');
    final before = at(
      'asr',
      const HDate(26, 7, 1448),
      tomorrow: const HDate(27, 7, 1448),
    );
    expect(lib.pick(before, 3)!.group.id, isNot('isra'));
    final night = at('sahar', const HDate(27, 7, 1448), beforeFajr: true);
    expect(lib.pick(night, 1)!.group.id, 'isra');
  });

  test('day occasion overrides the slot all day', () {
    final t = at('dhuhr', const HDate(9, 12, 1448));
    for (var n = 0; n < 10; n++) {
      expect(lib.pick(t, n)!.group.id, 'arafa');
    }
  });

  test('Ramadan and Friday alternate with the slot', () {
    final t = at('asr', const HDate(5, 9, 1448), weekday: DateTime.friday);
    final ids = {for (var n = 0; n < 100; n++) lib.pick(t, n)!.group.id};
    expect(ids, containsAll(['ramadan', 'jumua']));
    expect(ids.any((id) => id == 'asr' || id == 'general'), isTrue);
    // بعد مغرب الجمعة ينتهي الموسم الأسبوعي
    final late = at(
      'isha',
      const HDate(5, 6, 1448),
      weekday: DateTime.friday,
      afterMaghrib: true,
    );
    expect({
      for (var n = 0; n < 20; n++) lib.pick(late, n)!.group.id,
    }, isNot(contains('jumua')));
  });

  test('every text has content and a source', () {
    for (final g in lib.groups) {
      for (final n in g.items) {
        expect(n.source, isNotEmpty);
        expect(
          n.isShiir ? n.verses.isNotEmpty : n.text.isNotEmpty,
          isTrue,
          reason: n.id,
        );
      }
    }
  });
}
