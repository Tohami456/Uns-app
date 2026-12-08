import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import '../widgets/qibla_compass.dart';
import 'home.dart';

/// اتجاه ابتدائي لمعاينة الويب فقط: ‎?heading=…
final double? _demoHeading = double.tryParse(
  Uri.base.queryParameters['heading'] ?? '',
);

class TimesScreen extends StatefulWidget {
  const TimesScreen({super.key});
  @override
  State<TimesScreen> createState() => _TimesScreenState();
}

class _TimesScreenState extends State<TimesScreen> {
  late Timer _t;
  DateTime now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() => now = DateTime.now()),
    );
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final day = app.times.forDay(now);
    final np = app.times.nextPrayer(now);
    final qibla = app.times.qibla();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            '${app.prefs.placeName} · ${methods[app.prefs.method]}',
            style: TextStyle(color: c.muted, fontSize: 13),
          ),
          Text(
            dateLine(app, now),
            style: TextStyle(color: c.gold, fontSize: 13),
          ),
          const SizedBox(height: 14),
          QiblaCompass(
            qibla: qibla,
            lat: app.prefs.lat,
            lng: app.prefs.lng,
            initialHeading: _demoHeading,
          ),
          const SecTitle('مواقيت الصلاة اليوم'),
          Card(
            child: Column(
              children: [
                for (final k in prayerKeys)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: np?.key == k && dateOnly(np!.time) == dateOnly(now)
                          ? c.goldSoft.withValues(alpha: .7)
                          : null,
                      border: Border(
                        bottom: BorderSide(color: c.line.withValues(alpha: .6)),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          prayerNames[k]!,
                          style: const TextStyle(
                            fontFamily: fDisplay,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          app.fmtTime(day.prayers[k]!),
                          style: const TextStyle(
                            fontSize: 16,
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
          const SecTitle('مواعيد الأوراد'),
          Card(
            child: Column(
              children: [
                for (final k in slotOrder)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: c.line.withValues(alpha: .6)),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                app.book.slotName(k),
                                style: const TextStyle(
                                  fontFamily: fDisplay,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                slotHint[k]!,
                                style: TextStyle(color: c.muted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          app.fmtTime(day.slots[k]!),
                          style: const TextStyle(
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
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'مواعيد الأوراد تقديرية ويمكن ضبطها من الإعدادات.',
              style: TextStyle(color: c.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
