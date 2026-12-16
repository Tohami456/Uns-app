import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import '../widgets/qibla_compass.dart';

/// اتجاه ابتدائي لمعاينة الويب فقط: ‎?heading=…
final double? _demoHeading = double.tryParse(
  Uri.base.queryParameters['heading'] ?? '',
);

/// الصلوات المفروضة الخمس (بلا الشروق).
const fardKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

// ---------------- القبلة ----------------

class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            app.prefs.placeName,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.muted, fontSize: 13),
          ),
          const SizedBox(height: 14),
          QiblaCompass(
            qibla: app.times.qibla(),
            lat: app.prefs.lat,
            lng: app.prefs.lng,
            initialHeading: _demoHeading,
          ),
        ],
      ),
    );
  }
}

// ---------------- مواقيت الصلاة ----------------

/// مواقيت الصلوات المفروضة ليوم يختاره المستخدم (اليوم افتراضًا).
class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});
  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  DateTime day = dateOnly(DateTime.now());

  void _shift(int n) => setState(() => day = day.add(Duration(days: n)));

  Future<void> _pick() async {
    final d = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: DateTime(1940),
      lastDate: DateTime(2075, 12, 31),
      helpText: 'اختر التاريخ',
      cancelText: 'إلغاء',
      confirmText: 'عرض',
    );
    if (d != null) setState(() => day = dateOnly(d));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final now = DateTime.now();
    final today = dateOnly(now);
    final isToday = day == today;
    final t = app.times.forDay(day);
    final np = isToday ? app.times.nextPrayer(now) : null;
    final h = hijriOf(day, app.prefs.hijriAdjust);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('times-prev'),
                    tooltip: 'اليوم السابق',
                    onPressed: () => _shift(-1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  Expanded(
                    child: InkWell(
                      key: const Key('times-pick'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: _pick,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          children: [
                            Text(
                              '${weekdays[day.weekday - 1]}، ${app.num(h.d)} ${h.monthName} ${app.num(h.y)}هـ',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: fTitle,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${app.num(day.day)} ${gregMonths[day.month - 1]} ${app.num(day.year)}م',
                                  style: TextStyle(
                                    color: c.muted,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.calendar_month,
                                  size: 16,
                                  color: c.gold,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('times-next'),
                    tooltip: 'اليوم التالي',
                    onPressed: () => _shift(1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                ],
              ),
            ),
          ),
          if (!isToday)
            Align(
              child: TextButton(
                onPressed: () => setState(() => day = today),
                child: const Text('العودة إلى اليوم'),
              ),
            )
          else
            const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                for (final k in fardKeys)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 15,
                    ),
                    decoration: BoxDecoration(
                      color: np?.key == k && dateOnly(np!.time) == today
                          ? c.goldSoft.withValues(alpha: .7)
                          : null,
                      border: k == fardKeys.last
                          ? null
                          : Border(
                              bottom: BorderSide(
                                color: c.line.withValues(alpha: .6),
                              ),
                            ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          prayerNames[k]!,
                          style: const TextStyle(
                            fontFamily: fTitle,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (np?.key == k && dateOnly(np!.time) == today) ...[
                          const SizedBox(width: 8),
                          Text(
                            'القادمة',
                            style: TextStyle(color: c.gold, fontSize: 12),
                          ),
                        ],
                        const Spacer(),
                        Text(
                          app.fmtTime(t.prayers[k]!),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              '${app.prefs.placeName}، ${methods[app.prefs.method]}. '
              'يمكن تغيير المدينة وطريقة الحساب من الإعدادات.',
              style: TextStyle(color: c.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- المساجد القريبة ----------------

/// يفتح خرائط جوجل على المساجد القريبة من موقع المستخدم.
Future<void> openNearbyMosques(BuildContext context) async {
  final app = AppScope.of(context);
  final m = ScaffoldMessenger.of(context);
  var lat = app.prefs.lat, lng = app.prefs.lng;
  // موقع أدق إن كان الإذن ممنوحًا، دون طلبه من جديد.
  if (!kIsWeb) {
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse) {
        final p =
            await Geolocator.getLastKnownPosition() ??
            await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.medium,
                timeLimit: Duration(seconds: 8),
              ),
            );
        lat = p.latitude;
        lng = p.longitude;
      }
    } catch (_) {}
  }
  final q = Uri.encodeComponent('مسجد');
  final urls = [
    if (!kIsWeb) 'geo:$lat,$lng?q=$q',
    'https://www.google.com/maps/search/$q/@$lat,$lng,15z',
  ];
  for (final u in urls) {
    try {
      if (await launchUrl(
        Uri.parse(u),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {}
  }
  m.showSnackBar(const SnackBar(content: Text('تعذّر فتح الخرائط')));
}
