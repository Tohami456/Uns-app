import 'package:material_ui/material_ui.dart';

/// أيقونات خطية خاصة بأُنْس، مرسومة على شبكة 24×24.
/// يقبل المسار أوامر SVG: M L H V C S A Z بصيغتيها المطلقة والنسبية.
Path parseSvgPath(String d) {
  final tokens = RegExp(
    r'[a-zA-Z]|-?(?:\d+(?:\.\d*)?|\.\d+)',
  ).allMatches(d).map((m) => m[0]!).toList();
  final path = Path();
  var i = 0;
  var cmd = '';
  var cur = Offset.zero, start = Offset.zero;
  // نقطة التحكم الثانية لآخر منحنى، ليعكسها الأمر S.
  Offset? control;
  bool isCmd(String t) => RegExp(r'^[a-zA-Z]$').hasMatch(t);
  double n() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (isCmd(tokens[i])) cmd = tokens[i++];
    final rel = cmd == cmd.toLowerCase();
    final base = rel ? cur : Offset.zero;
    final op = cmd.toUpperCase();
    final previous = control;
    if (op != 'C' && op != 'S') control = null;
    switch (op) {
      case 'M':
        cur = base + Offset(n(), n());
        start = cur;
        path.moveTo(cur.dx, cur.dy);
        cmd = rel ? 'l' : 'L';
      case 'L':
        cur = base + Offset(n(), n());
        path.lineTo(cur.dx, cur.dy);
      case 'H':
        final x = n();
        cur = Offset(rel ? cur.dx + x : x, cur.dy);
        path.lineTo(cur.dx, cur.dy);
      case 'V':
        final y = n();
        cur = Offset(cur.dx, rel ? cur.dy + y : y);
        path.lineTo(cur.dx, cur.dy);
      case 'C':
        final a = base + Offset(n(), n());
        final b = base + Offset(n(), n());
        cur = base + Offset(n(), n());
        control = b;
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, cur.dx, cur.dy);
      case 'S':
        final a = previous == null ? cur : cur * 2 - previous;
        final b = base + Offset(n(), n());
        cur = base + Offset(n(), n());
        control = b;
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, cur.dx, cur.dy);
      case 'A':
        final rx = n(), ry = n(), rot = n(), large = n(), sweep = n();
        cur = base + Offset(n(), n());
        path.arcToPoint(
          cur,
          radius: Radius.elliptical(rx, ry),
          rotation: rot,
          largeArc: large != 0,
          clockwise: sweep != 0,
        );
      case 'Z':
        path.close();
        cur = start;
        // لا معاملات لأمر الإغلاق.
        if (i < tokens.length && !isCmd(tokens[i])) {
          throw FormatException('number after Z', d);
        }
      default:
        throw FormatException('unsupported command $cmd', d);
    }
  }
  return path;
}

String _dot(double x, double y, double r) =>
    'M${x - r} ${y}a$r $r 0 1 0 ${2 * r} 0a$r $r 0 1 0 ${-2 * r} 0z';

abstract final class Ic {
  static const home = 'M4 11l8-7 8 7v8a1 1 0 0 1-1 1h-4v-6H9v6H5a1 1 0 0 1-1-1z';
  static const awrad =
      'M7 4h11v13a3 3 0 0 1-3 3H6a3 3 0 0 1-3-3v-1h11v1a1.5 1.5 0 0 0 3 0M7 4v12M10 8h5M10 12h5';
  static final subha =
      '${_dot(12, 4, 2)}${_dot(17.5, 7, 2)}${_dot(17.5, 13, 2)}${_dot(12, 16, 2)}${_dot(6.5, 13, 2)}${_dot(6.5, 7, 2)}M12 18v4';
  static const quran =
      'M12 6c-2-1.5-4.5-1.8-8-1v9c3.5-.8 6-.5 8 1 2-1.5 4.5-1.8 8-1V5c-3.5-.8-6-.5-8 1zM12 6v9M7 17l10 4M17 17L7 21';
  static const wafa = 'M4 4v16h16M7 15l4-5 3 3 5-7';

  static const mosque =
      'M6 20v-8c0-3 3-4.5 6-7 3 2.5 6 4 6 7v8M3 20h18M10 20v-4a2 2 0 0 1 4 0v4M12 5V3M3 20v-9M21 20v-9';
  static const sunset =
      'M7 17a5 5 0 0 1 10 0M3 17h2M19 17h2M5.5 10.5l1.5 1.5M18.5 10.5L17 12M5 21h14M12 3v7M9 7l3 3 3-3';
  static const sahar =
      'M16 15.5A7 7 0 0 1 8.5 5a7.5 7.5 0 1 0 10 10 7 7 0 0 1-2.5.5zM17 4v4M15 6h4M20 10v2M19 11h2';
  static const sunrise =
      'M7 17a5 5 0 0 1 10 0M3 17h2M19 17h2M5.5 10.5l1.5 1.5M18.5 10.5L17 12M5 21h14M12 10V3M9 6l3-3 3 3';
  /// سجادة صلاة.
  static const rug =
      'M6 4h12v16H6zM9 17v-6c0-1.8 1.5-2.8 3-4 1.5 1.2 3 2.2 3 4v6zM8 4V2M12 4V2M16 4V2M8 20v2M12 20v2M16 20v2';
  static const dome =
      'M5 20v-6c0-4 4-5 7-8 3 3 7 4 7 8v6zM12 6V3M3 20h18M9 20v-3a3 3 0 0 1 6 0v3';
  static const shield = 'M12 3l7 3v5c0 5-3 8-7 10-4-2-7-5-7-10V6zM9 12l2 2 4-4';
  static const book =
      'M12 6c-2-1.5-5-2-8-1.5v13c3-.5 6 0 8 1.5 2-1.5 5-2 8-1.5v-13c-3-.5-6 0-8 1.5zM12 6v13';

  static final noon =
      '${_dot(12, 13, 4)}M12 3v3M4.5 7.5l2 2M19.5 7.5l-2 2M3 17h2M19 17h2M5 21h14';
  static final afternoon =
      '${_dot(12, 9, 4)}M12 2v1M4 9h1M19 9h1M6.5 3.5l.8.8M17.5 3.5l-.8.8M3 17h18M8 21h11';
  static const moon = 'M19 14.5A8 8 0 0 1 9.5 5a8 8 0 1 0 9.5 9.5z';
  static const heart =
      'M12 20s-7.5-4.5-7.5-10a4 4 0 0 1 7.5-2 4 4 0 0 1 7.5 2c0 5.5-7.5 10-7.5 10z';

  static const mic =
      'M12 3a3 3 0 0 1 3 3v5a3 3 0 0 1-6 0V6a3 3 0 0 1 3-3zM5 11a7 7 0 0 0 14 0M12 18v3M8 21h8';
  static const wave = 'M3 10v4M7 7v10M11 4v16M15 8v8M19 6v12M22 11v2';
  static const news =
      'M4 5h13v14H6a2 2 0 0 1-2-2zM17 9h3v8a2 2 0 0 1-3 1.7M7 9h7M7 13h7M7 16h4';
  static final compass = '${_dot(12, 12, 9)}M15.5 8.5l-2 5-5 2 2-5z';
  static const calendar =
      'M7 5h10a3 3 0 0 1 3 3v9a3 3 0 0 1-3 3H7a3 3 0 0 1-3-3V8a3 3 0 0 1 3-3zM4 10h16M8 3v4M16 3v4';
  /// سلسلة السند: أصل يتفرع إلى فرعين.
  static final tree =
      '${_dot(12, 4.5, 2.5)}M12 7v4M6 11h12M6 11v3M18 11v3${_dot(6, 17, 2.5)}${_dot(18, 17, 2.5)}';
  static const dua =
      'M11 20v-6L8 9.5V5.5a1.5 1.5 0 0 1 3 0V12M13 20v-6l3-4.5V5.5a1.5 1.5 0 0 0-3 0V12';
  static const video =
      'M5 6h10a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2zM17 10.5l4-2.5v8l-4-2.5M8.5 9.5v5l4-2.5z';
  static final clock = '${_dot(12, 12, 9)}M12 7v5l3.5 2';
  static const tasks = 'M4 6l1.5 1.5L8 5M4 12l1.5 1.5L8 11M4 18l1.5 1.5L8 17M11 6h9M11 12h9M11 18h9';
  static final settings =
      'M10.3 3.5h3.4l.5 2.4 1.7 1 2.3-.8 1.7 2.9-1.8 1.6v2l1.8 1.6-1.7 2.9-2.3-.8-1.7 1-.5 2.4h-3.4l-.5-2.4-1.7-1-2.3.8-1.7-2.9 1.8-1.6v-2L4.1 9l1.7-2.9 2.3.8 1.7-1z${_dot(12, 11.6, 2.8)}';
  static const bell = 'M6 16v-5a6 6 0 0 1 12 0v5l1.5 2h-15zM10 21h4';
}

class LineIcon extends StatelessWidget {
  final String d;
  final double size;
  final Color? color;
  const LineIcon(this.d, {super.key, this.size = 24, this.color});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _LinePainter(
        d,
        color ?? IconTheme.of(context).color ?? Colors.black,
      ),
    ),
  );
}

class _LinePainter extends CustomPainter {
  final String d;
  final Color color;
  _LinePainter(this.d, this.color);
  static final _cache = <String, Path>{};

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      _cache.putIfAbsent(d, () => parseSvgPath(d)),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.d != d || old.color != color;
}
