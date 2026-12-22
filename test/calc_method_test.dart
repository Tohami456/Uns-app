import 'package:flutter_test/flutter_test.dart';
import 'package:ons/services/calc_method.dart';
import 'package:ons/services/times.dart';
import 'package:ons/state/prefs.dart';

Prefs _in(String city) =>
    Prefs()..let((p) => useCity(p, cities.firstWhere((c) => c.id == city)));

extension on Prefs {
  void let(void Function(Prefs) f) => f(this);
}

void main() {
  test('each country gets its method', () {
    const want = {
      'SD': 'egyptian',
      'EG': 'egyptian',
      'NG': 'egyptian',
      'SY': 'egyptian',
      'SA': 'umm_al_qura',
      'ae': 'dubai',
      'KW': 'kuwait',
      'QA': 'qatar',
      'PK': 'karachi',
      'MA': 'morocco',
      'TR': 'turkey',
      'US': 'isna',
      'GB': 'mwl',
      'JP': 'mwl',
      '': 'egyptian',
    };
    want.forEach((c, m) => expect(methodForCountry(c), m, reason: c));
  });

  test('auto follows the location, a manual choice never changes', () {
    final p = _in('khartoum');
    expect(activeMethod(p).id, 'egyptian');
    useCity(p, cities.firstWhere((c) => c.id == 'makkah'));
    expect(activeMethod(p).id, 'umm_al_qura');

    p.method = 'egyptian';
    useCity(p, cities.firstWhere((c) => c.id == 'doha'));
    expect(activeMethod(p).id, 'egyptian');
    final back = Prefs.decode(p.encode());
    expect(back.method, 'egyptian');
    expect(back.country, 'QA');
  });

  test('older saves: the old default becomes auto, other choices stay', () {
    final a = Prefs.decode(
      '{"v":2,"cityId":"makkah","method":"egyptian","arabicDigits":false}',
    );
    expect(a.method, 'auto');
    expect(activeMethod(a).id, 'umm_al_qura');
    expect(a.arabicDigits, isFalse);
    expect(Prefs.decode('{"v":2,"method":"karachi"}').method, 'karachi');
    // موقع من الجهاز لم يُعرف بلده بعد.
    final g = Prefs.decode('{"v":2,"cityId":"gps","method":"egyptian"}');
    expect(countryOf(g).code, '');
    expect(activeMethod(g).id, 'egyptian');
  });

  test('Umm al-Qura isha: 90 minutes, 120 in Ramadan', () {
    final t = TimesService(_in('makkah'));
    int gap(DateTime d) {
      final x = t.prayersFor(d);
      return x['isha']!.difference(x['maghrib']!).inMinutes;
    }

    expect(gap(gregOfHijri(1448, 8, 20, 0)), 90);
    expect(gap(gregOfHijri(1448, 9, 10, 0)), 120);
    expect(gap(gregOfHijri(1448, 10, 2, 0)), 90);
  });

  test('every method gives ordered times', () {
    for (final m in calcMethods) {
      final p = _in('cairo')..method = m.id;
      final x = TimesService(p).prayersFor(DateTime(2026, 12, 22));
      final l = [for (final k in prayerKeys) x[k]!];
      for (var i = 1; i < l.length; i++) {
        expect(l[i].isAfter(l[i - 1]), isTrue, reason: '${m.id} $i');
      }
    }
  });
}
