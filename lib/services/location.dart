import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import 'times.dart';

/// نتيجة محاولة تحديد الموقع.
enum LocateStatus { ok, denied, off, failed }

class Located {
  final LocateStatus status;
  final double lat, lng;
  final String name;

  /// رمز البلد (ISO) واسمه، فارغان إن لم يُعرف.
  final String country, countryName;
  const Located(
    this.status, {
    this.lat = 0,
    this.lng = 0,
    this.name = '',
    this.country = '',
    this.countryName = '',
  });
}

/// تحديد موقع المستخدم من إذن الموقع، مع اسم المكان.
class LocationService {
  /// [ask]: هل نطلب الإذن إن لم يُمنح بعد؟ (عند أول تشغيل وزر الإعدادات نعم،
  /// وعند التحديث الصامت في كل تشغيل لا).
  static Future<Located> locate({bool ask = true}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const Located(LocateStatus.off);
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && ask) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever ||
          perm == LocationPermission.unableToDetermine) {
        return const Located(LocateStatus.denied);
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final place = await placeOf(pos.latitude, pos.longitude);
      return Located(
        LocateStatus.ok,
        lat: pos.latitude,
        lng: pos.longitude,
        name: place.name,
        country: place.country,
        countryName: place.countryName,
      );
    } catch (e) {
      debugPrint('locate failed: $e');
      return const Located(LocateStatus.failed);
    }
  }

  /// اسم المدينة وبلدها: من خدمة الهاتف بالعربية، وإلا أقرب مدينة معروفة، وإلا «موقعي الحالي».
  static Future<({String name, String country, String countryName})> placeOf(
    double lat,
    double lng,
  ) async {
    final near = nearestCity(lat, lng);
    var country = near?.country ?? '';
    var countryName = near?.countryName ?? '';
    if (!kIsWeb) {
      try {
        final ps = await Geocoding(
          locale: const Locale('ar'),
        ).placemarkFromCoordinates(lat, lng);
        if (ps.isNotEmpty) {
          final p = ps.first;
          final code = p.isoCountryCode?.trim() ?? '';
          if (code.isNotEmpty) {
            country = code.toUpperCase();
            countryName = p.country?.trim() ?? '';
          }
          for (final s in [
            p.locality,
            p.subAdministrativeArea,
            p.administrativeArea,
          ]) {
            if (s != null && s.trim().isNotEmpty) {
              return (
                name: s.trim(),
                country: country,
                countryName: countryName,
              );
            }
          }
        }
      } catch (e) {
        debugPrint('geocode failed: $e');
      }
    }
    return (
      name: near?.name ?? 'موقعي الحالي',
      country: country,
      countryName: countryName,
    );
  }

  /// أقرب مدينة من القائمة إن كانت على بعد [maxKm] أو أقل.
  static City? nearestCity(double lat, double lng, {double maxKm = 40}) {
    City? best;
    var bestKm = double.infinity;
    for (final c in cities) {
      final d = distanceKm(lat, lng, c.lat, c.lng);
      if (d < bestKm) {
        bestKm = d;
        best = c;
      }
    }
    return bestKm <= maxKm ? best : null;
  }

  static double distanceKm(double a1, double o1, double a2, double o2) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final da = rad(a2 - a1), dn = rad(o2 - o1);
    final h =
        math.pow(math.sin(da / 2), 2) +
        math.cos(rad(a1)) * math.cos(rad(a2)) * math.pow(math.sin(dn / 2), 2);
    return 2 * r * math.asin(math.sqrt(h));
  }
}
