import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// إحداثيات الكعبة المشرفة.
const kaabaLat = 21.422487, kaabaLng = 39.826206;

/// قراءة من حساس البوصلة: الاتجاه من الشمال الحقيقي بالدرجات.
class CompassReading {
  final double heading;

  /// تقدير الخطأ بالدرجات، أو سالب إن لم يتوفر.
  final double accuracy;

  /// حالة معايرة الحساس: ٠ غير موثوق … ٣ عالية، أو سالب إن لم تُعرف.
  final int status;

  /// شدة المجال المغناطيسي المقيسة والمتوقعة في الموقع (ميكروتسلا)،
  /// أو سالب إن لم تتوفر.
  final double field, expectedField;
  const CompassReading(
    this.heading,
    this.accuracy,
    this.status, {
    this.field = -1,
    this.expectedField = -1,
  });

  /// هل تحتاج البوصلة إلى معايرة (تحريك الجوال على شكل ٨)؟
  bool get needsCalibration => (status >= 0 && status <= 1) || accuracy > 25;

  /// مجال أقوى أو أضعف كثيرًا من مجال الأرض: غطاء مغناطيسي أو معدن قريب
  /// يحرف الاتجاه، ولو قال الجهاز إن الحساس معاير.
  bool get disturbed =>
      field > 0 &&
      expectedField > 0 &&
      (field > expectedField * 1.4 || field < expectedField * .6);

  /// هل أكّد الجهاز دقة القراءة؟
  bool get precise =>
      !needsCalibration &&
      !disturbed &&
      (status == 3 || (accuracy >= 0 && accuracy <= 10));
}

const _ch = EventChannel('ons/compass');

/// تيار قراءات البوصلة؛ يعطي خطأ إن لم يكن في الجهاز حساس.
Stream<CompassReading> compassStream(double lat, double lng) {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return Stream.error('unsupported');
  }
  return _ch.receiveBroadcastStream({'lat': lat, 'lng': lng}).map((e) {
    final m = e as Map;
    return CompassReading(
      (m['heading'] as num).toDouble(),
      (m['accuracy'] as num).toDouble(),
      (m['status'] as num).toInt(),
      field: (m['field'] as num?)?.toDouble() ?? -1,
      expectedField: (m['expectedField'] as num?)?.toDouble() ?? -1,
    );
  });
}

/// المسافة إلى مكة بالكيلومترات (دائرة عظمى).
double distanceToKaaba(double lat, double lng) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(kaabaLat - lat), dLng = rad(kaabaLng - lng);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat)) *
          math.cos(rad(kaabaLat)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// الفرق الأقصر بين زاويتين في المجال (‑١٨٠، ١٨٠].
double angleDiff(double to, double from) {
  var d = (to - from) % 360;
  if (d > 180) d -= 360;
  if (d <= -180) d += 360;
  return d;
}
