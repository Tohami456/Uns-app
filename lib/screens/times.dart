import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import 'home.dart';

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
            'المواقيت',
            style: TextStyle(fontFamily: fDisplay, fontSize: 30, color: c.ink),
          ),
          Text(
            '${app.prefs.placeName} · ${methods[app.prefs.method]}',
            style: TextStyle(color: c.muted, fontSize: 13),
          ),
          Text(
            dateLine(app, now),
            style: TextStyle(color: c.gold, fontSize: 13),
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
                            fontFamily: fText,
                            fontSize: 19,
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
                                  fontFamily: fText,
                                  fontSize: 17,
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
          const SecTitle('القبلة'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: CustomPaint(painter: _QiblaPainter(qibla, c)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'اتجاه القبلة ${app.num(qibla.round())}° من الشمال باتجاه عقارب الساعة.',
                      style: const TextStyle(fontSize: 14, height: 1.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QiblaPainter extends CustomPainter {
  final double deg;
  final UnsColors c;
  _QiblaPainter(this.deg, this.c);
  @override
  void paint(Canvas canvas, Size s) {
    final ctr = s.center(Offset.zero);
    final r = s.width / 2 - 2;
    canvas.drawCircle(ctr, r, Paint()..color = c.surface2);
    canvas.drawCircle(
      ctr,
      r,
      Paint()
        ..color = c.line
        ..style = PaintingStyle.stroke,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: 'ش',
        style: TextStyle(color: c.muted, fontSize: 11, fontFamily: fUi),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, Offset(ctr.dx - tp.width / 2, 3));
    final a = (deg - 90) * math.pi / 180;
    final tip = ctr + Offset(math.cos(a), math.sin(a)) * (r - 10);
    canvas.drawLine(
      ctr,
      tip,
      Paint()
        ..color = c.gold
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(tip, 5, Paint()..color = c.green);
  }

  @override
  bool shouldRepaint(_QiblaPainter old) => old.deg != deg;
}
