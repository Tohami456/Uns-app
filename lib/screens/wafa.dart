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
  final List<double?> points;
  final double total;
  final List<_Detail> details;
  const _Series(
    this.title,
    this.color,
    this.points,
    this.total,
    this.caption,
    this.details,
  );
}

const _subhaColor = Color(0xFF7A4320);

/// فترة المخطط: عدد أيامها، وكم يومًا تجمع كل نقطة فيه.
enum WafaPeriod {
  week('الأسبوع', 7, 1),
  month('الشهر', 28, 7);

  final String label;
  final int days, perPoint;
  const WafaPeriod(this.label, this.days, this.perPoint);
}

/// «وفائي»: الالتزام بالقراءة والتسبيح على هذا الجهاز خلال أسبوع أو شهر.
class WafaScreen extends StatefulWidget {
  const WafaScreen({super.key});
  @override
  State<WafaScreen> createState() => _WafaScreenState();
}

class _WafaScreenState extends State<WafaScreen> {
  int? open;
  WafaPeriod period = WafaPeriod.week;

  String _span(AppState app) =>
      period == WafaPeriod.week ? '${app.num(7)} أيام' : '${app.num(4)} أسابيع';

  /// [keys] أيام الفترة كلها، و[used] ما كان منها بعد بدء استخدام التطبيق.
  List<_Series> _series(AppState app, List<String> keys, List<String> used) {
    final span = _span(app);
    // نقاط المخطط: متوسط كل مجموعة أيام، وما سبق أول استخدام بلا نقطة.
    List<double?> points(double Function(String day) pct) => [
      for (var i = 0; i < keys.length; i += period.perPoint)
        switch (keys.sublist(i, i + period.perPoint).where(used.contains)) {
          final l when l.isEmpty => null,
          final l => average(l.map(pct)),
        },
    ];

    String pct(double v) => '${app.num((v * 100).round())}٪';

    _Detail entry(WirdEntry e) {
      if (e.pending) return (e.label, null, 'لم يُضف نصه');
      final v = average(used.map((d) => entryPct(app, e, d)));
      return (e.label, v, pct(v));
    }

    _Detail formula(int k) {
      final s = app.subha;
      if (s.target(k) > 0) {
        final v = average(
          used.map((d) => math.min<double>(s.countsOn(d)[k] / s.target(k), 1)),
        );
        return (subhaShort[k], v, pct(v));
      }
      final total = used.fold<int>(0, (a, d) => a + s.countsOn(d)[k]);
      return (subhaShort[k], null, app.num(total));
    }

    return [
      // التصنيفات الخمسة الأولى سوى النوافل، ثم السبحة.
      for (final cat in wirdCategories.where((c) => !c.optional).take(5))
        _Series(
          cat.title,
          Color(cat.color),
          points((d) => categoryPct(app, cat, d)),
          average(used.map((d) => categoryPct(app, cat, d))),
          cat == wirdCategories.first
              ? 'الالتزام بقراءة كل وقت خلال $span'
              : 'نسبة الإنجاز التفصيلية خلال $span',
          [for (final e in cat.entries) entry(e)],
        ),
      _Series(
        'السبحة',
        _subhaColor,
        points((d) => subhaPct(app.subha, d)),
        average(used.map((d) => subhaPct(app.subha, d))),
        'بـ«وِرْدِي» تظهر النسبة، وبدونه مجموع التسبيح خلال $span',
        [for (var k = 0; k < subhaFormulas.length; k++) formula(k)],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final days = lastDays(DateTime.now(), period.days);
    final keys = [for (final d in days) app.dayKey(d)];
    final first = app.firstUsedDay;
    final used = [
      for (final k in keys)
        if (k == keys.last || (first != null && k.compareTo(first) >= 0)) k,
    ];
    final series = _series(app, keys, used);
    Color tone(Color x) => dark ? Color.lerp(x, Colors.white, .4)! : x;

    return Column(
      children: [
        // البيت بنصه وتشكيله كما أرسله صاحب التطبيق، كل شطر في سطر.
        const GreenHeader(
          title: 'وفائِي',
          subtitle:
              'أَرزاقُهُ مَربُوطةٌ بِوفَائهِ\nومتى تأخَّرَ دُونَ عُذرٍ يُحْرمِ',
        ),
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
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'آخر ${_span(app)}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            for (final p in WafaPeriod.values)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: 6,
                                ),
                                child: ChoiceChip(
                                  key: Key('wafa-${p.name}'),
                                  label: Text(p.label),
                                  selected: period == p,
                                  showCheckmark: false,
                                  visualDensity: VisualDensity.compact,
                                  selectedColor: c.green,
                                  labelStyle: TextStyle(
                                    fontSize: 13,
                                    color: period == p ? c.greenInk : c.ink,
                                  ),
                                  onSelected: (_) => setState(() => period = p),
                                ),
                              ),
                          ],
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
                                for (final s in series)
                                  (tone(s.color), s.points),
                              ],
                              labels: period == WafaPeriod.week
                                  ? [
                                      for (final d in days)
                                        weekdays[d.weekday - 1],
                                    ]
                                  : [
                                      'قبل ${app.num(3)} أسابيع',
                                      'قبل أسبوعين',
                                      'قبل أسبوع',
                                      'آخر ${app.num(7)} أيام',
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
                      '${app.num((s.total * 100).round())}٪',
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
  final List<(Color, List<double?>)> lines;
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
      final path = Path();
      var started = false;
      for (var i = 0; i < values.length; i++) {
        final v = values[i];
        if (v == null) continue;
        started ? path.lineTo(x(i), y(v)) : path.moveTo(x(i), y(v));
        started = true;
      }
      canvas.drawPath(path, p);
      final last = values.last;
      if (last == null) continue;
      canvas.drawCircle(
        Offset(x(values.length - 1), y(last)),
        selected == k ? 4 : 2.5,
        Paint()..color = p.color,
      );
    }
  }

  @override
  bool shouldRepaint(_Chart old) => true;
}
