import 'package:flutter_test/flutter_test.dart';
import 'package:ons/services/times.dart';

void main() {
  test('upcoming occasions are ordered and start from today', () {
    final now = DateTime(2026, 12, 8);
    final list = upcomingOccasions(now, 0, count: occasions.length);
    expect(list.length, occasions.length);
    for (var i = 1; i < list.length; i++) {
      expect(list[i].daysLeft >= list[i - 1].daysLeft, isTrue);
    }
    final first = list.first;
    expect(first.hijri.m, 7);
    expect(first.hijri.d, 27);
    expect(first.occasion.night, isTrue);
    // الليلة تبدأ مساء اليوم السابق
    expect(first.startDay, first.day.subtract(const Duration(days: 1)));
    expect(first.startDay.difference(now).inDays, first.daysLeft);
  });

  test('days left wording', () {
    String n(Object x) => '$x';
    expect(daysLeftText(0, n), 'اليوم');
    expect(daysLeftText(0, n, night: true), 'الليلة');
    expect(daysLeftText(2, n), 'بعد يومين');
    expect(daysLeftText(5, n), 'بعد 5 أيام');
    expect(daysLeftText(19, n), 'بعد 19 يومًا');
  });
}
