import 'package:flutter_test/flutter_test.dart';
import 'package:ons/services/location.dart';
import 'package:ons/state/prefs.dart';

void main() {
  test('a fresh install has no location yet', () {
    expect(Prefs().locationSet, isFalse);
    expect(Prefs.decode(null).locationSet, isFalse);
  });

  test('older saves keep a city the user chose, but ask the default one', () {
    expect(Prefs.decode('{"cityId":"makkah"}').locationSet, isTrue);
    expect(Prefs.decode('{"cityId":"gps"}').locationSet, isTrue);
    expect(Prefs.decode('{"cityId":"khartoum"}').locationSet, isFalse);
    expect(Prefs.decode(Prefs().encode()).locationSet, isFalse);
  });

  test('nearest known city within 40 km', () {
    expect(LocationService.nearestCity(21.40, 39.85)?.id, 'makkah');
    expect(LocationService.nearestCity(0, 0), isNull);
  });
}
