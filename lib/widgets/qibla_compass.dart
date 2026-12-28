import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/compass.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

/// بوصلة القبلة التفاعلية: يدور القرص مع حركة الجوال، وتشير الإبرة
/// إلى الكعبة، ويهتز الجوال ويتوهج القرص عند الاتجاه إلى القبلة.
class QiblaCompass extends StatefulWidget {
  final double qibla, lat, lng;

  /// اتجاه ابتدائي للمعاينة فقط (حين لا يوجد حساس).
  final double? initialHeading;
  const QiblaCompass({
    super.key,
    required this.qibla,
    required this.lat,
    required this.lng,
    this.initialHeading,
  });

  @override
  State<QiblaCompass> createState() => _QiblaCompassState();
}

class _QiblaCompassState extends State<QiblaCompass> {
  StreamSubscription<CompassReading>? _sub;
  double? _heading; // بعد التنعيم
  double _sin = 0, _cos = 1;
  CompassReading? _last;
  bool _manual = false;
  bool _aligned = false;
  double? _dragAngle;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(QiblaCompass old) {
    super.didUpdateWidget(old);
    if (old.lat != widget.lat || old.lng != widget.lng) _listen();
  }

  void _listen() {
    _sub?.cancel();
    _sub = compassStream(widget.lat, widget.lng).listen(
      _onReading,
      onError: (_) {
        if (!mounted) return;
        setState(() {
          _manual = true;
          _heading ??= widget.initialHeading ?? 0;
          _checkAligned();
        });
      },
    );
  }

  void _onReading(CompassReading r) {
    if (!mounted) return;
    // تنعيم على الدائرة (جيب وجيب تمام) حتى لا يقفز القرص عند ٣٦٠°.
    final a = r.heading * math.pi / 180;
    const k = .22;
    if (_heading == null) {
      _sin = math.sin(a);
      _cos = math.cos(a);
    } else {
      _sin += (math.sin(a) - _sin) * k;
      _cos += (math.cos(a) - _cos) * k;
    }
    setState(() {
      _last = r;
      _manual = false;
      _heading = (math.atan2(_sin, _cos) * 180 / math.pi + 360) % 360;
      _checkAligned();
    });
  }

  void _checkAligned() {
    final d = angleDiff(widget.qibla, _heading ?? 0).abs();
    final now = _aligned ? d <= 5 : d <= 2.5;
    if (now && !_aligned) HapticFeedback.heavyImpact();
    _aligned = now;
  }

  // في غياب الحساس: تدوير القرص بالإصبع.
  void _drag(Offset local, Size size, {bool start = false}) {
    final c = size.center(Offset.zero);
    final ang = math.atan2(local.dy - c.dy, local.dx - c.dx) * 180 / math.pi;
    if (!start && _dragAngle != null) {
      setState(() {
        _heading = ((_heading ?? 0) - angleDiff(ang, _dragAngle!) + 360) % 360;
        _checkAligned();
      });
    }
    _dragAngle = ang;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final h = _heading;
    final diff = h == null ? null : angleDiff(widget.qibla, h);
    final km = distanceToKaaba(widget.lat, widget.lng);

    String status;
    if (h == null) {
      status = 'جارٍ تشغيل البوصلة…';
    } else if (_aligned) {
      status = 'أنت متّجه إلى القبلة';
    } else {
      final n = app.num(diff!.abs().round());
      status = diff > 0 ? 'استدر يمينًا $n°' : 'استدر يسارًا $n°';
    }

    final disturbed = _last?.disturbed ?? false;
    final calib = disturbed || (_last?.needsCalibration ?? false);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.greenDeep, const Color(0xFF00301F)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'اتجاه القبلة',
                style: TextStyle(
                  fontFamily: fDisplay,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: c.lite,
                ),
              ),
              const Spacer(),
              // لا حكم على الدقة قبل وصول أول قراءة.
              if (_manual || _last != null)
                _Chip(
                  _manual
                      ? 'وضع يدوي'
                      : disturbed
                      ? 'تشويش مغناطيسي'
                      : calib
                      ? 'تحتاج معايرة'
                      : (_last?.precise ?? false)
                      ? 'دقة عالية'
                      : 'دقة متوسطة',
                  warn: _manual || calib,
                ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, box) {
              final side = math.min(box.maxWidth, 300.0);
              final size = Size(side, side);
              return GestureDetector(
                onPanStart: _manual
                    ? (d) => _drag(d.localPosition, size, start: true)
                    : null,
                onPanUpdate: _manual
                    ? (d) => _drag(d.localPosition, size)
                    : null,
                child: SizedBox.fromSize(
                  size: size,
                  child: CustomPaint(
                    painter: _DialPainter(
                      heading: h ?? 0,
                      qibla: widget.qibla,
                      aligned: _aligned,
                      c: c,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 250),
            style: TextStyle(
              fontFamily: fDisplay,
              fontSize: _aligned ? 24 : 21,
              fontWeight: FontWeight.w700,
              color: _aligned ? c.lite : Colors.white,
            ),
            child: Text(status, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 6),
          Text(
            'القبلة ${app.num(widget.qibla.round())}° من الشمال الحقيقي'
            ' · مكة على بُعد ${app.num(_fmtKm(km))} كم',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .75),
              fontSize: 13,
            ),
          ),
          if (calib || _manual) ...[
            const SizedBox(height: 10),
            Text(
              _manual
                  ? 'لا يتوفر حساس بوصلة هنا؛ أدِر القرص بإصبعك.'
                  : disturbed
                  ? 'الاتجاه غير موثوق الآن: انزع الغطاء المغناطيسي وابتعد عن المعادن والأجهزة، ثم حرّك الجوال على شكل رقم ٨.'
                  : 'الاتجاه غير موثوق الآن: حرّك الجوال في الهواء على شكل رقم ٨ لمعايرة البوصلة، وأبعده عن المعادن والمغناطيس.',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.lite, fontSize: 12.5, height: 1.6),
            ),
          ] else if (h != null) ...[
            const SizedBox(height: 10),
            Text(
              'ضع الجوال مسطّحًا في يدك وأدِر جسمك حتى تصل الكعبة إلى السهم.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: .6),
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _fmtKm(double km) {
  final s = km.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('٬');
    b.write(s[i]);
  }
  return b.toString();
}

class _Chip extends StatelessWidget {
  final String text;
  final bool warn;
  const _Chip(this.text, {this.warn = false});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: warn
            ? c.accent.withValues(alpha: .18)
            : Colors.white.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: warn ? c.accent : Colors.white.withValues(alpha: .25),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: warn ? c.lite : Colors.white.withValues(alpha: .85),
          fontSize: 12,
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  final double heading, qibla;
  final bool aligned;
  final OnsColors c;
  _DialPainter({
    required this.heading,
    required this.qibla,
    required this.aligned,
    required this.c,
  });

  static const _gold = Color(0xFFE3B23C);
  static const _goldLite = Color(0xFFFFE08A);

  /// موضع على القرص لزاوية بوصلة (من الشمال باتجاه عقارب الساعة)
  /// بعد تدوير القرص بعكس اتجاه الجوال.
  Offset _at(Offset ctr, double bearing, double r) {
    final a = (bearing - heading - 90) * math.pi / 180;
    return ctr + Offset(math.cos(a), math.sin(a)) * r;
  }

  @override
  void paint(Canvas canvas, Size s) {
    final ctr = s.center(Offset.zero);
    final R = s.width / 2 - 14;

    // توهج عند الاتجاه إلى القبلة.
    if (aligned) {
      canvas.drawCircle(
        ctr,
        R + 6,
        Paint()
          ..color = _goldLite.withValues(alpha: .55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      );
    }

    // القرص.
    canvas.drawCircle(
      ctr,
      R,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0xFF0F6B47), const Color(0xFF033823)],
        ).createShader(Rect.fromCircle(center: ctr, radius: R)),
    );

    // نجمة ثمانية خافتة في الوسط.
    canvas.save();
    canvas.translate(ctr.dx, ctr.dy);
    canvas.rotate(-heading * math.pi / 180);
    final star = Paint()
      ..color = _gold.withValues(alpha: .13)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final q = R * .5;
    for (final rot in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.rotate(rot);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: q, height: q),
        star,
      );
      canvas.restore();
    }
    canvas.drawCircle(Offset.zero, q * .42, star);
    canvas.restore();

    // الحلقات.
    final ring = Paint()
      ..color = _gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(ctr, R, ring);
    canvas.drawCircle(
      ctr,
      R - 30,
      ring
        ..strokeWidth = .8
        ..color = _gold.withValues(alpha: .5),
    );

    // التدريج.
    for (var d = 0; d < 360; d += 5) {
      final major = d % 30 == 0;
      final p1 = _at(ctr, d.toDouble(), R - 2);
      final p2 = _at(ctr, d.toDouble(), R - (major ? 13 : 7));
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = major ? _goldLite : Colors.white.withValues(alpha: .45)
          ..strokeWidth = major ? 2 : 1,
      );
    }

    // الجهات الأربع.
    const dirs = {0: 'ش', 90: 'ق', 180: 'ج', 270: 'غ'};
    dirs.forEach((d, t) {
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            color: d == 0 ? const Color(0xFFFF8A7A) : Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            fontFamily: fUi,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      final p = _at(ctr, d.toDouble(), R - 22);
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    });

    // الإبرة نحو الكعبة.
    final kaabaR = R - 58;
    final tip = _at(ctr, qibla, kaabaR - 22);
    final tail = _at(ctr, qibla + 180, R * .28);
    final perpA = (qibla - heading) * math.pi / 180; // عمودي على الإبرة
    final w = Offset(math.cos(perpA), math.sin(perpA)) * 7;
    final needle = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(ctr.dx + w.dx, ctr.dy + w.dy)
      ..lineTo(tail.dx, tail.dy)
      ..lineTo(ctr.dx - w.dx, ctr.dy - w.dy)
      ..close();
    canvas.drawShadow(needle, Colors.black, 4, false);
    canvas.drawPath(
      needle,
      Paint()
        ..shader = LinearGradient(
          colors: const [_goldLite, _gold, Color(0xFF8A6210)],
        ).createShader(Rect.fromPoints(tail, tip)),
    );
    canvas.drawCircle(ctr, 9, Paint()..color = _gold);
    canvas.drawCircle(ctr, 4.5, Paint()..color = const Color(0xFF033823));

    // الكعبة.
    final kc = _at(ctr, qibla, kaabaR);
    canvas.drawCircle(
      kc,
      27,
      Paint()
        ..color = (aligned ? _goldLite : Colors.white).withValues(
          alpha: aligned ? .35 : .12,
        ),
    );
    drawKaaba(canvas, kc, 38);

    // سهم ثابت أعلى القرص: اتجاه الجوال.
    final top = Offset(ctr.dx, ctr.dy - R - 2);
    final arrow = Path()
      ..moveTo(top.dx, top.dy + 4)
      ..lineTo(top.dx - 10, top.dy - 12)
      ..lineTo(top.dx + 10, top.dy - 12)
      ..close();
    canvas.drawPath(arrow, Paint()..color = aligned ? _goldLite : Colors.white);
  }

  @override
  bool shouldRepaint(_DialPainter o) =>
      o.heading != heading || o.qibla != qibla || o.aligned != aligned;
}

/// رسم الكعبة المشرفة بمنظور ثلاثي الأبعاد: كسوة سوداء وحزام ذهبي وباب.
void drawKaaba(Canvas canvas, Offset center, double size) {
  final s = size;
  final fw = s * .58, fh = s * .62; // الواجهة
  final dx = s * .3, dy = s * .16; // عمق الجانب
  final x0 = center.dx - (fw + dx) / 2;
  final y0 = center.dy - (fh + dy) / 2 + dy;

  final front = Rect.fromLTWH(x0, y0, fw, fh);
  final side = Path()
    ..moveTo(x0 + fw, y0)
    ..lineTo(x0 + fw + dx, y0 - dy)
    ..lineTo(x0 + fw + dx, y0 - dy + fh)
    ..lineTo(x0 + fw, y0 + fh)
    ..close();
  final topP = Path()
    ..moveTo(x0, y0)
    ..lineTo(x0 + dx, y0 - dy)
    ..lineTo(x0 + fw + dx, y0 - dy)
    ..lineTo(x0 + fw, y0)
    ..close();

  canvas.drawShadow(
    Path()
      ..addRect(front)
      ..addPath(side, Offset.zero),
    Colors.black,
    3,
    false,
  );
  canvas.drawRect(front, Paint()..color = const Color(0xFF151515));
  canvas.drawPath(side, Paint()..color = const Color(0xFF050505));
  canvas.drawPath(topP, Paint()..color = const Color(0xFF3A3A3A));

  // الحزام الذهبي.
  const gold = Color(0xFFE3B23C);
  final by = y0 + fh * .2, bh = fh * .11;
  canvas.drawRect(Rect.fromLTWH(x0, by, fw, bh), Paint()..color = gold);
  canvas.drawPath(
    Path()
      ..moveTo(x0 + fw, by)
      ..lineTo(x0 + fw + dx, by - dy)
      ..lineTo(x0 + fw + dx, by - dy + bh)
      ..lineTo(x0 + fw, by + bh)
      ..close(),
    Paint()..color = const Color(0xFFB8891E),
  );
  // نقوش خفيفة على الحزام.
  final dots = Paint()..color = const Color(0xFF151515).withValues(alpha: .55);
  for (var i = 1; i < 6; i++) {
    canvas.drawCircle(Offset(x0 + fw * i / 6, by + bh / 2), bh * .16, dots);
  }

  // الباب.
  final door = Rect.fromLTWH(x0 + fw * .58, y0 + fh * .45, fw * .24, fh * .42);
  canvas.drawRRect(
    RRect.fromRectAndCorners(
      door,
      topLeft: Radius.circular(fw * .05),
      topRight: Radius.circular(fw * .05),
    ),
    Paint()..color = gold,
  );
  canvas.drawLine(
    Offset(door.center.dx, door.top + 2),
    Offset(door.center.dx, door.bottom),
    Paint()
      ..color = const Color(0xFF8A6210)
      ..strokeWidth = .8,
  );
}
