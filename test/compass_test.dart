import 'package:adhan/adhan.dart';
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
  test('qibla bearing in known cities', () {
    double q(double lat, double lng) => Qibla(Coordinates(lat, lng)).direction;
    expect(q(15.5007, 32.5599), closeTo(48, 1)); // الخرطوم
    expect(q(24.7136, 46.6753), closeTo(244, 1)); // الرياض
    expect(q(16.889, 42.551), closeTo(331, 1)); // جازان
  });
  test('high accuracy only when the phone confirms it', () {
    CompassReading r(double acc, int st, [double f = 40]) =>
        CompassReading(0, acc, st, field: f, expectedField: 40);
    expect(r(-1, 3).precise, isTrue);
    expect(r(-1, -1).precise, isFalse); // حالة غير معروفة
    expect(r(-1, -1).needsCalibration, isFalse);
    expect(r(-1, 1).needsCalibration, isTrue);
    expect(r(40, 3).needsCalibration, isTrue);
    // معاير بقول الجهاز، لكن المجال ليس مجال الأرض وحده.
    expect(r(-1, 3, 90).disturbed, isTrue);
    expect(r(-1, 3, 15).disturbed, isTrue);
    expect(r(-1, 3, 90).precise, isFalse);
    // نسخة iOS لا ترسل شدة المجال.
    expect(const CompassReading(0, 5, 3).disturbed, isFalse);
  });
}
