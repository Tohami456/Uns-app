import 'package:material_ui/material_ui.dart';

import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

/// تقويم هجري مع التاريخ الميلادي والمناسبات.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  int offset = 0; // بالأشهر الهجرية
  DateTime? selected;

  /// أول يوم ميلادي في الشهر الهجري المطلوب.
  DateTime _monthStart(int adj) {
    var d = dateOnly(DateTime.now());
    var h = hijriOf(d, adj);
    d = d.subtract(Duration(days: h.d - 1));
    for (var i = 0; i < offset.abs(); i++) {
      if (offset > 0) {
        d = d.add(const Duration(days: 30));
        h = hijriOf(d, adj);
        d = d.subtract(Duration(days: h.d - 1));
      } else {
        d = d.subtract(const Duration(days: 1));
        h = hijriOf(d, adj);
        d = d.subtract(Duration(days: h.d - 1));
      }
    }
    return d;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final adj = app.prefs.hijriAdjust;
    final start = _monthStart(adj);
    final h0 = hijriOf(start, adj);
    final days = <DateTime>[];
    for (
      var d = start;
      hijriOf(d, adj).m == h0.m;
      d = d.add(const Duration(days: 1))
    ) {
      days.add(d);
    }
    final today = dateOnly(DateTime.now());
    // السبت أول الأسبوع
    final lead = (start.weekday + 1) % 7;
    final events = <(DateTime, List<String>)>[
      for (final d in days)
        if (occasionsOf(hijriOf(d, adj)).isNotEmpty)
          (d, occasionsOf(hijriOf(d, adj))),
    ];
    final sel = selected ?? today;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            'التقويم',
            style: TextStyle(fontFamily: fDisplay, fontSize: 30, color: c.ink),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() => offset--),
                icon: const Icon(Icons.chevron_right),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${h0.monthName} ${app.num(h0.y)}هـ',
                      style: const TextStyle(
                        fontFamily: fText,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${gregMonths[days.first.month - 1]}${days.first.month != days.last.month ? ' – ${gregMonths[days.last.month - 1]}' : ''} ${app.num(days.last.year)}',
                      style: TextStyle(color: c.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => setState(() => offset++),
                icon: const Icon(Icons.chevron_left),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final w in [
                'سبت',
                'أحد',
                'اثنين',
                'ثلاثاء',
                'أربعاء',
                'خميس',
                'جمعة',
              ])
                Expanded(
                  child: Center(
                    child: Text(
                      w,
                      style: TextStyle(color: c.muted, fontSize: 11),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            childAspectRatio: .86,
            children: [
              for (var i = 0; i < lead; i++) const SizedBox(),
              for (final d in days)
                _day(
                  context,
                  app,
                  d,
                  d == today,
                  d == sel,
                  occasionsOf(hijriOf(d, adj)).isNotEmpty,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Builder(
                builder: (context) {
                  final h = hijriOf(sel, adj);
                  final o = occasionsOf(h);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${weekdays[sel.weekday - 1]} ${app.num(h.d)} ${h.monthName} ${app.num(h.y)}هـ',
                        style: const TextStyle(
                          fontFamily: fText,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${app.num(sel.day)} ${gregMonths[sel.month - 1]} ${app.num(sel.year)}م',
                        style: TextStyle(color: c.muted, fontSize: 13),
                      ),
                      if (o.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        for (final x in o)
                          Text('• $x', style: TextStyle(color: c.gold)),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
          if (events.isNotEmpty) ...[
            const SecTitle('مناسبات الشهر'),
            for (final e in events)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: Text(
                      '${app.num(hijriOf(e.$1, adj).d)}\n${hijriOf(e.$1, adj).monthName}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: c.gold,
                        fontFamily: fText,
                        height: 1.3,
                      ),
                    ),
                    title: Text(
                      e.$2.join(' · '),
                      style: const TextStyle(
                        fontFamily: fText,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${weekdays[e.$1.weekday - 1]} ${app.num(e.$1.day)} ${gregMonths[e.$1.month - 1]}',
                    ),
                  ),
                ),
              ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'التقويم على حساب أم القرى، ويمكن تعديله يومًا أو يومين من الإعدادات بحسب رؤية بلدك.',
              style: TextStyle(color: c.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _day(
    BuildContext context,
    AppState app,
    DateTime d,
    bool isToday,
    bool isSel,
    bool occ,
  ) {
    final c = context.c;
    final h = hijriOf(d, app.prefs.hijriAdjust);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => selected = d),
      child: Container(
        decoration: BoxDecoration(
          color: isToday ? c.green : c.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSel ? c.gold : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Stack(
          children: [
            if (occ)
              Positioned(
                top: 4,
                left: 4,
                child: StarMark(size: 8, color: c.gold),
              ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    app.num(h.d),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isToday ? c.greenInk : c.ink,
                    ),
                  ),
                  Text(
                    app.num(d.day),
                    style: TextStyle(
                      fontSize: 10,
                      color: isToday ? c.gold : c.muted,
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
