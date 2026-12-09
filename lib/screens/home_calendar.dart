import 'package:material_ui/material_ui.dart';

import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

const _weekNames = ['سبت', 'أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة'];

/// تقويم أسفل الصفحة الرئيسية: شريط أسبوع يتسع إلى الشهر كاملًا،
/// ولليوم المختار تاريخه الهجري والميلادي ومناسبته ومواقيت صلاته.
class HomeCalendar extends StatefulWidget {
  const HomeCalendar({super.key});
  @override
  State<HomeCalendar> createState() => _HomeCalendarState();
}

class _HomeCalendarState extends State<HomeCalendar> {
  /// اليوم المختار، والمحور الذي يُعرض أسبوعه أو شهره.
  DateTime sel = dateOnly(DateTime.now());
  DateTime focus = dateOnly(DateTime.now());
  bool month = false;

  DateTime _weekStart(DateTime d) =>
      d.subtract(Duration(days: (d.weekday + 1) % 7)); // السبت أول الأسبوع

  List<DateTime> _monthDays(int adj) {
    final h = hijriOf(focus, adj);
    final start = focus.subtract(Duration(days: h.d - 1));
    return [
      for (
        var d = start;
        hijriOf(d, adj).m == h.m;
        d = d.add(const Duration(days: 1))
      )
        d,
    ];
  }

  void _move(int dir, int adj) => setState(() {
    if (!month) {
      focus = focus.add(Duration(days: 7 * dir));
    } else {
      final days = _monthDays(adj);
      focus = dir > 0
          ? days.last.add(const Duration(days: 1))
          : days.first.subtract(const Duration(days: 1));
    }
  });

  String _range(List<DateTime> days, int adj) {
    final a = hijriOf(days.first, adj), b = hijriOf(days.last, adj);
    return a.m == b.m ? a.monthName : '${a.monthName} – ${b.monthName}';
  }

  String _gRange(AppState app, List<DateTime> days) {
    final a = days.first, b = days.last;
    final m = a.month == b.month
        ? gregMonths[a.month - 1]
        : '${gregMonths[a.month - 1]} – ${gregMonths[b.month - 1]}';
    return '$m ${app.num(b.year)}م';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final adj = app.prefs.hijriAdjust;
    final today = dateOnly(DateTime.now());

    final ws = _weekStart(focus);
    final week = [for (var i = 0; i < 7; i++) ws.add(Duration(days: i))];
    final mdays = _monthDays(adj);
    final shown = month ? mdays : week;
    final hy = hijriOf(shown.last, adj).y;

    Widget dayCell(DateTime d, {required bool compact}) {
      final h = hijriOf(d, adj);
      final isSel = d == sel, isToday = d == today;
      final occ = occasionsOf(h).isNotEmpty;
      final fg = isSel ? c.greenInk : c.ink;
      return InkWell(
        key: Key('cal-${d.month}-${d.day}'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => sel = d),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: compact ? 4 : 8),
          decoration: BoxDecoration(
            color: isSel ? c.green : null,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isToday && !isSel ? c.gold : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!compact)
                Text(
                  _weekNames[(d.weekday + 1) % 7],
                  style: TextStyle(
                    fontSize: 11,
                    color: isSel
                        ? c.lite
                        : (d.weekday == DateTime.friday ? c.gold : c.muted),
                  ),
                ),
              Text(
                app.num(h.d),
                style: TextStyle(
                  fontSize: compact ? 16 : 19,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
              Text(
                app.num(d.day),
                style: TextStyle(
                  fontSize: 10,
                  height: 1.2,
                  color: isSel ? c.lite : c.muted,
                ),
              ),
              SizedBox(
                height: 7,
                child: occ
                    ? Center(
                        child: StarMark(
                          size: 6,
                          color: isSel ? c.lite : c.gold,
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      );
    }

    final lead = (mdays.first.weekday + 1) % 7;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: month ? 'الشهر السابق' : 'الأسبوع السابق',
                      onPressed: () => _move(-1, adj),
                      icon: const Icon(Icons.chevron_right),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            '${_range(shown, adj)} ${app.num(hy)}هـ',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: fDisplay,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            _gRange(app, shown),
                            style: TextStyle(color: c.muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: month ? 'الشهر التالي' : 'الأسبوع التالي',
                      onPressed: () => _move(1, adj),
                      icon: const Icon(Icons.chevron_left),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (!month)
                  Row(
                    children: [
                      for (final d in week)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: dayCell(d, compact: false),
                          ),
                        ),
                    ],
                  )
                else ...[
                  Row(
                    children: [
                      for (final w in _weekNames)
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
                  const SizedBox(height: 4),
                  GridView.count(
                    crossAxisCount: 7,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    childAspectRatio: 1.05,
                    children: [
                      for (var i = 0; i < lead; i++) const SizedBox(),
                      for (final d in mdays) dayCell(d, compact: true),
                    ],
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton.icon(
                      key: const Key('cal-toggle'),
                      onPressed: () => setState(() {
                        month = !month;
                        focus = sel;
                      }),
                      icon: Icon(
                        month ? Icons.expand_less : Icons.expand_more,
                        color: c.greenText,
                      ),
                      label: Text(
                        month ? 'عرض الأسبوع' : 'الشهر كاملًا',
                        style: TextStyle(color: c.greenText),
                      ),
                    ),
                    if (sel != today || !shown.contains(today))
                      TextButton(
                        onPressed: () => setState(() {
                          sel = today;
                          focus = today;
                        }),
                        child: Text('اليوم', style: TextStyle(color: c.gold)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        _DayCard(day: sel, isToday: sel == today),
      ],
    );
  }
}

/// تاريخ اليوم المختار ومناسبته ومواقيت صلاته.
class _DayCard extends StatelessWidget {
  final DateTime day;
  final bool isToday;
  const _DayCard({required this.day, required this.isToday});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final h = hijriOf(day, app.prefs.hijriAdjust);
    final occ = occasionsOf(h);
    final pr = app.times.forDay(day).prayers;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${weekdays[day.weekday - 1]} ${app.num(h.d)} ${h.monthName} ${app.num(h.y)}هـ',
                        style: const TextStyle(
                          fontFamily: fDisplay,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${app.num(day.day)} ${gregMonths[day.month - 1]} ${app.num(day.year)}م',
                        style: TextStyle(color: c.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (isToday)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: c.goldSoft,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: c.gold.withValues(alpha: .5)),
                    ),
                    child: Text(
                      'اليوم',
                      style: TextStyle(
                        color: c.gold,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (occ.isNotEmpty)
            Container(
              color: c.goldSoft.withValues(alpha: .6),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  StarMark(size: 10, color: c.gold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      occ.join(' · '),
                      style: TextStyle(
                        color: c.gold,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Divider(height: 1, color: c.line.withValues(alpha: .6)),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            child: Wrap(
              children: [
                for (final k in prayerKeys)
                  FractionallySizedBox(
                    widthFactor: 1 / 3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          Text(
                            prayerNames[k]!,
                            style: TextStyle(color: c.muted, fontSize: 12),
                          ),
                          Text(
                            app.fmtTime(pr[k]!),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
