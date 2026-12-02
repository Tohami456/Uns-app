import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// ألوان أُنْس: أخضر بدرجة العلم السعودي وذهبي على عاجي، ومقابلها الليلي.
@immutable
class UnsColors extends ThemeExtension<UnsColors> {
  final Color bg, surface, surface2, ink, muted, line;
  final Color green, greenInk, greenSoft, gold, goldSoft;
  final Color quran, rep, repBg, done, danger;

  const UnsColors({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.ink,
    required this.muted,
    required this.line,
    required this.green,
    required this.greenInk,
    required this.greenSoft,
    required this.gold,
    required this.goldSoft,
    required this.quran,
    required this.rep,
    required this.repBg,
    required this.done,
    required this.danger,
  });

  static const light = UnsColors(
    bg: Color(0xFFEFEDE3),
    surface: Color(0xFFFAF9F3),
    surface2: Color(0xFFE6E3D5),
    ink: Color(0xFF1B2A23),
    muted: Color(0xFF5F6B62),
    line: Color(0xFFD7D2BF),
    green: Color(0xFF006C35),
    greenInk: Color(0xFFF4EFDD),
    greenSoft: Color(0xFFD5EADC),
    gold: Color(0xFF9C7630),
    goldSoft: Color(0xFFEFE4C8),
    quran: Color(0xFF006C35),
    rep: Color(0xFF7A3E12),
    repBg: Color(0xFFF3E7CF),
    done: Color(0xFF2F7A55),
    danger: Color(0xFFA23B2E),
  );

  static const dark = UnsColors(
    bg: Color(0xFF0B1512),
    surface: Color(0xFF122019),
    surface2: Color(0xFF1A2C24),
    ink: Color(0xFFECE5CF),
    muted: Color(0xFF9AA79D),
    line: Color(0xFF25392F),
    green: Color(0xFF005A2C),
    greenInk: Color(0xFFEFE6C8),
    greenSoft: Color(0xFF14412A),
    gold: Color(0xFFD3AF64),
    goldSoft: Color(0xFF3A3220),
    quran: Color(0xFF7FC6A4),
    rep: Color(0xFFEFC77E),
    repBg: Color(0xFF2A2517),
    done: Color(0xFF6CC195),
    danger: Color(0xFFE08A7C),
  );

  @override
  UnsColors copyWith() => this;

  @override
  UnsColors lerp(UnsColors? other, double t) => t < .5 ? this : (other ?? this);
}

extension UnsThemeX on BuildContext {
  UnsColors get c => Theme.of(this).extension<UnsColors>()!;
}

const fText = 'Amiri';
const fQuran = 'AmiriQuran';
const fDisplay = 'ArefRuqaa';
const fUi = 'Plex';

const fontSteps = [17.0, 19.0, 21.0, 24.0, 28.0];

ThemeData buildTheme(Brightness b) {
  final c = b == Brightness.dark ? UnsColors.dark : UnsColors.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: c.green,
    brightness: b,
    primary: b == Brightness.dark ? c.gold : c.green,
    secondary: c.gold,
    surface: c.surface,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.bg,
    fontFamily: fUi,
    extensions: [c],
    dividerColor: c.line,
    textTheme: Typography.material2021().black.apply(
      fontFamily: fUi,
      bodyColor: c.ink,
      displayColor: c.ink,
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.line),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      indicatorColor: c.goldSoft,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontFamily: fUi,
          fontSize: 12,
          color: c.ink,
          fontWeight: FontWeight.w500,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? c.green : c.muted,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.gold : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.goldSoft : null,
      ),
    ),
  );
}

/// نقش الخاتم: نجمة ثمانية متكررة.
class KhatamPainter extends CustomPainter {
  final Color color;
  final double cell;
  const KhatamPainter(this.color, {this.cell = 44});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final r = cell * .32;
    for (double y = cell / 2; y < size.height + cell; y += cell) {
      for (double x = cell / 2; x < size.width + cell; x += cell) {
        for (final rot in [0.0, math.pi / 4]) {
          final path = Path();
          for (var i = 0; i < 4; i++) {
            final a = rot + i * math.pi / 2 + math.pi / 4;
            final pt = Offset(x + r * math.cos(a), y + r * math.sin(a));
            i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
          }
          path.close();
          canvas.drawPath(path, p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(KhatamPainter old) => old.color != color;
}

/// نجمة الخاتم الصغيرة (أيقونة زخرفية).
class StarMark extends StatelessWidget {
  final double size;
  final Color? color;
  const StarMark({super.key, this.size = 14, this.color});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _Star(color ?? context.c.gold)),
  );
}

class _Star extends CustomPainter {
  final Color color;
  _Star(this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color;
    final r = s.width / 2 * .78;
    final ctr = s.center(Offset.zero);
    for (final rot in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.translate(ctr.dx, ctr.dy);
      canvas.rotate(rot);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: r * 1.5, height: r * 1.5),
        p,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Star old) => old.color != color;
}

/// رأس على هيئة محراب.
class MihrabClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) {
    final p = Path();
    final w = s.width, h = s.height;
    const top = 26.0;
    p.moveTo(0, h);
    p.lineTo(0, top + 40);
    p.quadraticBezierTo(0, top, w * .25, top - 4);
    p.quadraticBezierTo(w * .45, top - 8, w / 2, 0);
    p.quadraticBezierTo(w * .55, top - 8, w * .75, top - 4);
    p.quadraticBezierTo(w, top, w, top + 40);
    p.lineTo(w, h);
    p.close();
    return p;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class ArchHeader extends StatelessWidget {
  final String? over;
  final String title;
  final String? under;
  const ArchHeader({super.key, this.over, required this.title, this.under});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ClipPath(
      clipper: MihrabClipper(),
      child: Container(
        color: c.green,
        padding: const EdgeInsets.fromLTRB(20, 44, 20, 22),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: KhatamPainter(c.gold.withValues(alpha: .16)),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  if (over != null)
                    Text(
                      over!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.gold, fontSize: 13),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: fDisplay,
                      fontSize: 30,
                      color: c.greenInk,
                      height: 1.5,
                    ),
                  ),
                  if (under != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        under!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: c.greenInk.withValues(alpha: .8),
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SecTitle extends StatelessWidget {
  final String text;
  const SecTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 22, 0, 10),
    child: Row(
      children: [
        const StarMark(),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontFamily: fText,
            fontSize: 21,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Container(height: 1, color: context.c.line)),
      ],
    ),
  );
}

/// حلقة تقدّم دائرية.
class Ring extends StatelessWidget {
  final double value;
  final double size;
  final Widget child;
  final Color? color;
  const Ring({
    super.key,
    required this.value,
    this.size = 64,
    required this.child,
    this.color,
  });
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        SizedBox.expand(
          child: CircularProgressIndicator(
            value: value.clamp(0, 1),
            strokeWidth: size * .1,
            backgroundColor: context.c.surface2,
            color: color ?? context.c.gold,
          ),
        ),
        child,
      ],
    ),
  );
}

/// اسم التطبيق «أُنْس» بالذهبي.
/// لا يتوفر خط ثلث مجاني، فنستعمل أميري العريض (نسخ كلاسيكي) أقرب المتاح إليه.
class AppName extends StatelessWidget {
  final double size;
  const AppName({super.key, this.size = 34});
  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.srcIn,
    shaderCallback: (r) => const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFF6E27A), Color(0xFFD4AF37), Color(0xFFA67C1B)],
    ).createShader(r),
    child: Text(
      'أُنْس',
      style: TextStyle(
        fontFamily: fText,
        fontWeight: FontWeight.w700,
        fontSize: size,
        height: 1.6,
        color: Colors.white,
        shadows: const [Shadow(color: Color(0x55000000), blurRadius: 6)],
      ),
    ),
  );
}
