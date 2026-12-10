import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ons/data/day_cycle.dart';
import 'package:ons/data/models.dart';

void main() {
  final book = AwradBook.fromJson(
    jsonDecode(File('assets/data/awrad.min.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('the day strip starts at dhuhr and holds every timed wird once', () {
    expect(dayCycle.first.key, 'dhuhr');
    expect(dayCycle.last.key, 'duha');
    final ids = [for (final w in dayCycle) ...w.ids];
    expect(ids.toSet().length, ids.length);
    final timed = book.sections.where((s) => s.slot != null).map((s) => s.id);
    expect(ids.toSet(), timed.toSet());
    for (final w in dayCycle) {
      expect(w.sections(book).length, w.ids.length, reason: w.key);
    }
  });

  test('the wird whose time has come is the first one not finished', () {
    expect(currentCycleWird('maghrib', (_) => false).key, 'maghrib');
    expect(currentCycleWird('maghrib', (w) => w.key == 'maghrib').key, 'ratib');
    expect(currentCycleWird('isha', (w) => w.key == 'isha').key, 'nabi');
    expect(currentCycleWird('subh', (_) => false).key, 'subh');
  });
}
