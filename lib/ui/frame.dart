import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// بروازٌ من أشكال خماسية يدور على حافة الرأس، ووسطه خالٍ للنص.
enum FrameStyle {
  /// مخمسات متشابكة، قائمة ومقلوبة، تشترك في أضلاعها.
  pentagons,

  /// نجوم خماسية بين خطين.
  stars,

  /// خطان رفيعان بينهما في الأركان والمنتصفات زهرة من ستة مخمسات.
  rosettes,
}

class PentaFrame extends CustomPainter {
  final FrameStyle style;
  final Color color;
  final BorderRadius radius;
  final double inset, band;
  const PentaFrame({
    required this.style,
    required this.color,
    required this.radius,
    this.inset = 10,
    this.band = 12,
  });

  static List<Offset> _poly(Offset c, double r, int n, double rot) => [
    for (var i = 0; i < n; i++)
      c + Offset.fromDirection(rot + i * 2 * math.pi / n, r),
  ];

  static List<Offset> _star(Offset c, double r, double rot) => [
    for (var i = 0; i < 10; i++)
      c + Offset.fromDirection(rot + i * math.pi / 5, i.isEven ? r : r * .382),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    double rad(double r, double least) => math.max(r - inset, least);
    final rr = RRect.fromRectAndCorners(
      (Offset.zero & size).deflate(inset),
      topLeft: Radius.circular(rad(radius.topLeft.x, 12)),
      topRight: Radius.circular(rad(radius.topRight.x, 12)),
      bottomLeft: Radius.circular(rad(radius.bottomLeft.x, 12)),
      bottomRight: Radius.circular(rad(radius.bottomRight.x, 12)),
    );
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = band * .075
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    final m = (Path()..addRRect(rr)).computeMetrics().first;

    // ينقل نقطة من الشريط المستقيم (u على طوله، v عبر عرضه) إلى المسار.
    Offset at(double u, double v) {
      final t = m.getTangentForOffset(u % m.length)!;
      return t.position + Offset(-t.vector.dy, t.vector.dx) * v;
    }

    Path warp(List<Offset> pts) =>
        Path()..addPolygon([for (final p in pts) at(p.dx, p.dy)], true);

    void rails(double off) {
      canvas.drawRRect(rr.inflate(off), line);
      canvas.drawRRect(rr.deflate(off), line);
    }

    switch (style) {
      case FrameStyle.pentagons:
        final a = band / 2.127;
        final n = (m.length / (a * 2.618)).round();
        final p = m.length / n;
        final cr = a * .8507;
        for (var i = 0; i < n; i++) {
          final up = Offset(i * p, (1.0635 - .5878 - .6882) * a);
          final down = Offset((i + .5) * p, -(1.0635 - .5878 - .6882) * a);
          canvas.drawPath(warp(_poly(up, cr, 5, -math.pi / 2)), line);
          canvas.drawPath(warp(_poly(down, cr, 5, math.pi / 2)), line);
          canvas.drawPath(warp(_poly(up, cr * .34, 5, -math.pi / 2)), fill);
          canvas.drawPath(warp(_poly(down, cr * .34, 5, math.pi / 2)), fill);
        }
        rails(band * .66);
      case FrameStyle.stars:
        rails(band * .5);
        final n = (m.length / (band * 1.5)).round();
        final p = m.length / n;
        for (var i = 0; i < n; i++) {
          final s = i.isEven ? -1 : 1;
          canvas.drawPath(
            warp(_star(Offset(i * p, 0), band * .34, s * math.pi / 2)),
            fill,
          );
          canvas.drawPath(
            warp(_poly(Offset((i + .5) * p, 0), band * .13, 5, -s * math.pi / 2)),
            line,
          );
        }
      case FrameStyle.rosettes:
        final r = rr.outerRect;
        final nodes = <Offset>[];
        for (final (corner, q, sx, sy) in [
          (r.topLeft, rr.tlRadiusX, 1, 1),
          (r.topRight, rr.trRadiusX, -1, 1),
          (r.bottomLeft, rr.blRadiusX, 1, -1),
          (r.bottomRight, rr.brRadiusX, -1, -1),
        ]) {
          final k = q * (1 - math.sqrt1_2);
          nodes.add(corner + Offset(sx * k, sy * k));
        }
        if (r.width > 200) nodes.addAll([r.topCenter, r.bottomCenter]);
        if (r.height > 200) nodes.addAll([r.centerLeft, r.centerRight]);
        final big = band * .78;
        canvas.save();
        for (final o in nodes) {
          canvas.clipPath(
            Path()
              ..fillType = PathFillType.evenOdd
              ..addRect((Offset.zero & size).inflate(9))
              ..addOval(Rect.fromCircle(center: o, radius: big * 1.22)),
          );
        }
        rails(band * .13);
        canvas.restore();
        // مخمس في الوسط وخمسة حوله تشاركه أضلاعه.
        final cr = big / 2.618;
        final apo = cr * math.cos(math.pi / 5);
        for (final o in nodes) {
          canvas.drawPath(
            Path()..addPolygon(_poly(o, cr, 5, -math.pi / 2), true),
            fill,
          );
          for (var i = 0; i < 5; i++) {
            final d = -math.pi / 2 + math.pi / 5 + i * 2 * math.pi / 5;
            canvas.drawPath(
              Path()..addPolygon(
                _poly(o + Offset.fromDirection(d, apo * 2), cr, 5, d),
                true,
              ),
              line,
            );
          }
        }
    }
  }

  @override
  bool shouldRepaint(PentaFrame old) =>
      old.style != style || old.color != color || old.band != band;
}
