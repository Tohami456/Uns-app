import 'package:flutter_test/flutter_test.dart';
import 'package:ons/services/compass.dart';

void main() {
  test('angleDiff picks the shorter turn', () {
    expect(angleDiff(48, 80), -32);
    expect(angleDiff(10, 350), 20);
    expect(angleDiff(350, 10), -20);
  });
  test('distance Khartoum to Makkah is about 1010 km', () {
    expect(distanceToKaaba(15.5007, 32.5599), closeTo(1010, 15));
  });
}
