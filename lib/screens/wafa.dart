import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/categories.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../state/stats.dart';
import '../state/subha.dart';
import '../ui/theme.dart';

/// بند تفصيلي: اسمه، ونسبته إن وُجدت، وما يُكتب بجانبه.
typedef _Detail = (String, double?, String);

class _Series {
  final String title, caption;
  final Color color;
  final List<double> days;
  final List<_Detail> details;
  const _Series(this.title, this.color, this.days, this.caption, this.details);
}

const _subhaColor = Color(0xFF7A4320);

/// «وفائي»: التزام الأيام السبعة الأخيرة من القراءة والتسبيح على هذا الجهاز.
class WafaScreen extends StatefulWidget {
  const WafaScreen({super.key});
  @override
  State<WafaScreen> createState() => _WafaScreenState();
}

class _WafaScreenState extends State<WafaScreen> {
  int? open;

  List<_Series> _series(AppState app, List<String> keys) {
    String pct(double v) => '${app.num((v * 100).round())}٪';

    _Detail entry(WirdEntry e) {
      if (e.pending) return (e.label, null, 'لم يُضف نصه');
      final v = average(keys.map((d) => entryPct(app, e, d)));
      return (e.label, v, pct(v));
    }

    _Detail formula(int k) {
      final s = app.subha;
      if (s.target(k) > 0) {
        final v = average(
          keys.map((d) => math.min<double>(s.countsOn(d)[k] / s.target(k), 1)),
        );
        return (subhaShort[k], v, pct(v));
      }
      final total = keys.fold<int>(0, (a, d) => a + s.countsOn(d)[k]);
      return (subhaShort[k], null, app.num(total));
    }

    return [
      // التصنيفات الخمسة الأولى، ثم السبحة.
      for (final cat in wirdCategories.take(5))
        _Series(
          cat.title,
          Color(cat.color),
          [for (final d in keys) categoryPct(app, cat, d)],
          cat == wirdCategories.first
              ? 'الالتزام بقراءة كل وقت خلال ${app.num(7)} أيام'
              : 'نسبة الإنجاز التفصيلية خلال ${app.num(7)} أيام',
          [for (final e in cat.entries) entry(e)],
        ),
      _Series(
        'السبحة',
        _subhaColor,
        [for (final d in keys) subhaPct(app.subha, d)],
        'بـ«وِرْدِي» تظهر النسبة، وبدونه مجموع التسبيح خلال ${app.num(7)} أيام',
        [for (var k = 0; k < subhaFormulas.length; k++) formula(k)],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final days = lastDays(DateTime.now());
    final keys = [for (final d in days) app.dayKey(d)];
    final series = _series(app, keys);
    Color tone(Color x) => dark ? Color.lerp(x, Colors.white, .4)! : x;

    return Column(
      children: [
        const GreenHeader(title: 'وفائِي', subtitle: 'أرزاقه مربوطةٌ بوفائهِ'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          'آخر ${app.num(7)} أيام',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        label: 'مخطط خطي لنسبة إنجاز الأوراد',
                        child: SizedBox(
                          height: 190,
                          child: CustomPaint(
                            painter: _Chart(
                              lines: [
                                for (final s in series) (tone(s.color), s.days),
                              ],
                              labels: [
                                for (final d in days) weekdays[d.weekday - 1],
                              ],
                              percents: [
                                for (final v in [0, 50, 100]) '${app.num(v)}٪',
                              ],
                              selected: open,
                              grid: c.line,
                              text: c.muted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'اضغط على أي ورد لإبراز خطه وعرض نسبه التفصيلية',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted, fontSize: 12),
              ),
              const SizedBox(height: 6),
              for (var i = 0; i < series.length; i++)
                _legend(context, app, i, series[i], tone(series[i].color)),
              const SizedBox(height: 4),
              Text(
                'تُحسب من قراءتك وتسبيحك على هذا الجهاز، ويبدأ كل يوم عند منتصف الليل. '
                'السبحة تُقاس على «وِرْدِي»، وبدونه على ${app.num(subhaDefaultGoal)} تسبيحة في اليوم.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legend(
    BuildContext context,
    AppState app,
    int i,
    _Series s,
    Color color,
  ) {
    final c = context.c;
    final expanded = open == i;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => setState(() => open = expanded ? null : i),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    CircleAvatar(radius: 7, backgroundColor: color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${app.num((average(s.days) * 100).round())}٪',
                      style: TextStyle(
                        color: color,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Icon(
                      expanded ? Icons.expand_less : Icons.expand_more,
                      color: c.muted,
                    ),
                  ],
                ),
              ),
            ),
            if (expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      s.caption,
                      style: TextStyle(color: c.muted, fontSize: 12),
                    ),
                    for (final d in s.details)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 112,
                              child: Text(
                                d.$1,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            Expanded(
                              child: d.$2 == null
                                  ? const SizedBox()
                                  : LinearProgressIndicator(
                                      value: d.$2,
                                      minHeight: 8,
                                      borderRadius: BorderRadius.circular(4),
                                      color: color,
                                      backgroundColor: c.surface2,
                                    ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              d.$3,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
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

/// مخطط خطي من اليمين (الأقدم) إلى اليسار (اليوم).
class _Chart extends CustomPainter {
  final List<(Color, List<double>)> lines;
  final List<String> labels, percents;
  final int? selected;
  final Color grid, text;
  _Chart({
    required this.lines,
    required this.labels,
    required this.percents,
    required this.selected,
    required this.grid,
    required this.text,
  });

  void _label(Canvas canvas, String s, Offset center) {
    final t = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(fontFamily: fUi, fontSize: 10, color: text),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    t.paint(canvas, center - Offset(t.width / 2, t.height / 2));
    t.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 22.0, axis = 40.0, top = 8.0, bottom = 24.0;
    final right = size.width - axis - 16;
    final h = size.height - top - bottom;
    final step = (right - left) / (labels.length - 1);
    double x(int i) => right - i * step;
    double y(double v) => top + h * (1 - v.clamp(0.0, 1.0));

    final g = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var j = 0; j < 3; j++) {
      final yy = y(j / 2);
      canvas.drawLine(Offset(left - 8, yy), Offset(right + 8, yy), g);
      _label(canvas, percents[j], Offset(size.width - axis / 2, yy));
    }
    for (var i = 0; i < labels.length; i++) {
      _label(canvas, labels[i], Offset(x(i), size.height - 10));
    }
    // الخط المختار يُرسم آخرًا ليبقى فوق غيره.
    final order = [
      for (var i = 0; i < lines.length; i++)
        if (i != selected) i,
      ?selected,
    ];
    for (final k in order) {
      final (color, values) = lines[k];
      final dim = selected != null && selected != k;
      final p = Paint()
        ..color = color.withValues(alpha: dim ? .18 : 1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected == k ? 3.5 : 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final path = Path()..moveTo(x(0), y(values[0]));
      for (var i = 1; i < values.length; i++) {
        path.lineTo(x(i), y(values[i]));
      }
      canvas.drawPath(path, p);
      canvas.drawCircle(
        Offset(x(values.length - 1), y(values.last)),
        selected == k ? 4 : 2.5,
        Paint()..color = p.color,
      );
    }
  }

  @override
  bool shouldRepaint(_Chart old) => true;
}
