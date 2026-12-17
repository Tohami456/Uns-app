import 'package:flutter_test/flutter_test.dart';
import 'package:ons/data/fasting.dart';
import 'package:ons/services/times.dart';

void main() {
  String? on(int y, int m, int d) => sunnahFast(gregOfHijri(y, m, d, 0), 0);

  test('named fasting days', () {
    expect(on(1448, 12, 9), 'صيام يوم عرفة');
    expect(on(1448, 1, 9), contains('تاسوعاء'));
    expect(on(1448, 1, 10), 'صيام يوم عاشوراء');
    expect(on(1448, 1, 11), contains('الحادي عشر'));
    expect(on(1448, 3, 14), 'صيام الأيام البيض');
  });

  test('no sunnah fast on Eids, tashreeq or in Ramadan', () {
    for (final (m, d) in [
      (10, 1),
      (12, 10),
      (12, 11),
      (12, 12),
      (12, 13),
      (9, 1),
      (9, 14),
      (9, 29),
    ]) {
      expect(on(1448, m, d), isNull, reason: '$d/$m');
    }
  });

  test('Monday and Thursday outside the exceptions', () {
    var mon = 0, thu = 0;
    for (var i = 0; i < 60; i++) {
      final d = DateTime(2026, 12, 1).add(Duration(days: i));
      final h = hijriOf(d, 0);
      if (h.m == 9 || (h.m == 12 && h.d >= 10 && h.d <= 13)) continue;
      final r = sunnahFast(d, 0);
      if (d.weekday == DateTime.monday) {
        expect(r, isNotNull);
        mon++;
      } else if (d.weekday == DateTime.thursday) {
        expect(r, isNotNull);
        thu++;
      } else if (h.d < 13 || h.d > 15) {
        if (!(h.m == 12 && h.d == 9) && !(h.m == 1 && h.d >= 9 && h.d <= 11)) {
          expect(r, isNull, reason: '$d');
        }
      }
    }
    expect(mon, greaterThan(5));
    expect(thu, greaterThan(5));
  });
}
