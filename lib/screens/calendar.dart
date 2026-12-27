import 'package:material_ui/material_ui.dart';

import '../data/day_cycle.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

/// تقويم بالشهر الهجري أو الميلادي، مع التاريخ المقابل والمناسبات.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  /// يوم يقع في الشهر المعروض، هجريًّا كان العرض أو ميلاديًّا.
  DateTime shown = dateOnly(DateTime.now());
  DateTime? selected;

  static DateTime _plus(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days);

  /// أيام الشهر (الهجري أو الميلادي) الذي يقع فيه [shown].
  List<DateTime> _monthDays(bool greg, int adj) {
    if (greg) {
      final n = DateTime(shown.year, shown.month + 1, 0).day;
      return [
        for (var i = 1; i <= n; i++) DateTime(shown.year, shown.month, i),
      ];
    }
    final first = _plus(shown, 1 - hijriOf(shown, adj).d);
    final m = hijriOf(first, adj).m;
    return [for (var d = first; hijriOf(d, adj).m == m; d = _plus(d, 1)) d];
  }

  /// يبدّل العرض ويبقى على اليوم المختار إن كان ظاهرًا، وإلا فعلى الشهر المعروض.
  void _setGreg(AppState app, List<DateTime> days, bool greg) {
    final sel = selected ?? dateOnly(DateTime.now());
    shown = days.contains(sel) ? sel : days[days.length ~/ 2];
    app.updatePrefs((p) => p.calendarGreg = greg);
  }

  /// اسم الشهر وسنته، أو الشهران إن امتدّت الأيام على شهرين.
  String _hijriTitle(AppState app, List<DateTime> days, int adj) {
    final a = hijriOf(days.first, adj), b = hijriOf(days.last, adj);
    if (a.m == b.m) return '${a.monthName} ${app.num(a.y)}هـ';
    final y = a.y == b.y ? '' : ' ${app.num(a.y)}';
    return '${a.monthName}$y – ${b.monthName} ${app.num(b.y)}هـ';
  }

  String _gregTitle(AppState app, List<DateTime> days) {
    final a = days.first, b = days.last;
    if (a.month == b.month) {
      return '${gregMonths[a.month - 1]} ${app.num(a.year)}م';
    }
    final y = a.year == b.year ? '' : ' ${app.num(a.year)}';
    return '${gregMonths[a.month - 1]}$y – ${gregMonths[b.month - 1]} ${app.num(b.year)}م';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final adj = app.prefs.hijriAdjust;
    final greg = app.prefs.calendarGreg;
    final days = _monthDays(greg, adj);
    final hijriTitle = _hijriTitle(app, days, adj);
    final gregTitle = _gregTitle(app, days);
    final today = dateOnly(DateTime.now());
    // الأحد أول الأسبوع
    final lead = days.first.weekday % 7;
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
          SegmentedButton<bool>(
            key: const Key('cal-mode'),
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('هجري')),
              ButtonSegment(value: true, label: Text('ميلادي')),
            ],
            selected: {greg},
            onSelectionChanged: (v) => _setGreg(app, days, v.first),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() => shown = _plus(days.first, -1)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      greg ? gregTitle : hijriTitle,
                      key: const Key('cal-title'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: fDisplay,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      greg ? hijriTitle : gregTitle,
                      style: TextStyle(color: c.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => setState(() => shown = _plus(days.last, 1)),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final w in [
                'الأحد',
                'الاثنين',
                'الثلاثاء',
                'الأربعاء',
                'الخميس',
                'الجمعة',
                'السبت',
              ])
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        w,
                        style: TextStyle(color: c.muted, fontSize: 11),
                      ),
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
                  app.tasks.onDay(app.dayKey(d), app.dayKey()).isNotEmpty,
                  specialOn(d).isNotEmpty,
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
                  final hijri =
                      '${app.num(h.d)} ${h.monthName} ${app.num(h.y)}هـ';
                  final gregorian =
                      '${app.num(sel.day)} ${gregMonths[sel.month - 1]} ${app.num(sel.year)}م';
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${weekdays[sel.weekday - 1]} ${greg ? gregorian : hijri}',
                        style: const TextStyle(
                          fontFamily: fDisplay,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        greg ? hijri : gregorian,
                        style: TextStyle(color: c.muted, fontSize: 13),
                      ),
                      if (o.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        for (final x in o)
                          Text('• $x', style: TextStyle(color: c.gold)),
                      ],
                      for (final x in specialOn(sel))
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Icon(Icons.star_rounded, size: 16, color: c.gold),
                              const SizedBox(width: 6),
                              Expanded(child: Text(x)),
                            ],
                          ),
                        ),
                      for (final t in app.tasks.onDay(
                        app.dayKey(sel),
                        app.dayKey(),
                      ))
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Icon(
                                t.done
                                    ? Icons.check_box
                                    : Icons.check_box_outline_blank,
                                size: 18,
                                color: t.done ? c.done : c.muted,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  t.title,
                                  style: TextStyle(
                                    color: t.done ? c.muted : c.ink,
                                    decoration: t.done
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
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
                        fontFamily: fDisplay,
                        fontSize: 15,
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
          const SecTitle('محوّل التاريخ'),
          const DateConverterCard(),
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
    bool tasks,
    bool special,
  ) {
    final c = context.c;
    final h = hijriOf(d, app.prefs.hijriAdjust);
    final greg = app.prefs.calendarGreg;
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
                    app.num(greg ? d.day : h.d),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isToday ? c.greenInk : c.ink,
                    ),
                  ),
                  Text(
                    app.num(greg ? h.d : d.day),
                    style: TextStyle(
                      fontSize: 10,
                      color: isToday ? c.lite : c.muted,
                    ),
                  ),
                  // نقطة المهام (من «المهام») ونقطة ذهبية لأوراد اليوم الخاصة (صيام، مولد).
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        key: tasks ? Key('cal-task-${d.day}') : null,
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tasks
                              ? (isToday ? c.lite : c.accent)
                              : Colors.transparent,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Container(
                        key: special ? Key('cal-special-${d.day}') : null,
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: special
                              ? (isToday ? c.lite : c.gold)
                              : Colors.transparent,
                        ),
                      ),
                    ],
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

/// تحويل تاريخ من الميلادي إلى الهجري وبالعكس، لأي يوم ماضٍ أو قادم.
class DateConverterCard extends StatefulWidget {
  const DateConverterCard({super.key});
  @override
  State<DateConverterCard> createState() => _DateConverterCardState();
}

class _DateConverterCardState extends State<DateConverterCard> {
  bool fromHijri = false;
  DateTime greg = dateOnly(DateTime.now());
  int? hd, hm, hy;

  void _initHijri(int adj) {
    if (hy != null) return;
    final h = hijriOf(greg, adj);
    hd = h.d;
    hm = h.m;
    hy = h.y;
  }

  Future<void> _pickGreg() async {
    final d = await showDatePicker(
      context: context,
      initialDate: greg,
      firstDate: gregMin,
      lastDate: gregMax,
      helpText: 'اختر التاريخ الميلادي',
      cancelText: 'إلغاء',
      confirmText: 'تحويل',
    );
    if (d != null) setState(() => greg = dateOnly(d));
  }

  Widget _drop<T>(
    String label,
    T value,
    List<(T, String)> items,
    ValueChanged<T> on, {
    Key? key,
  }) => Expanded(
    child: DropdownButtonFormField<T>(
      key: key,
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final it in items)
          DropdownMenuItem(value: it.$1, child: Text(it.$2)),
      ],
      onChanged: (v) {
        if (v != null) on(v);
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final adj = app.prefs.hijriAdjust;
    _initHijri(adj);
    final maxD = hijriMonthLength(hy!, hm!);
    if (hd! > maxD) hd = maxD;

    late final String big, small;
    if (fromHijri) {
      final g = gregOfHijri(hy!, hm!, hd!, adj);
      big = '${app.num(g.day)} ${gregMonths[g.month - 1]} ${app.num(g.year)}م';
      small = weekdays[g.weekday - 1];
    } else {
      final h = hijriOf(greg, adj);
      big = '${app.num(h.d)} ${h.monthName} ${app.num(h.y)}هـ';
      small = weekdays[greg.weekday - 1];
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('من الميلادي')),
                ButtonSegment(value: true, label: Text('من الهجري')),
              ],
              selected: {fromHijri},
              onSelectionChanged: (v) => setState(() => fromHijri = v.first),
            ),
            const SizedBox(height: 14),
            if (!fromHijri)
              OutlinedButton.icon(
                key: const Key('conv-greg'),
                onPressed: _pickGreg,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  '${app.num(greg.day)} ${gregMonths[greg.month - 1]} ${app.num(greg.year)}م',
                ),
              )
            else
              Row(
                children: [
                  _drop<int>(
                    'اليوم',
                    hd!,
                    [for (var i = 1; i <= maxD; i++) (i, app.num(i))],
                    (v) => setState(() => hd = v),
                    key: const Key('conv-hd'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Row(
                      children: [
                        _drop<int>(
                          'الشهر',
                          hm!,
                          [
                            for (var i = 1; i <= 12; i++)
                              (i, hijriMonths[i - 1]),
                          ],
                          (v) => setState(() => hm = v),
                          key: const Key('conv-hm'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _drop<int>(
                    'السنة',
                    hy!,
                    [
                      for (var i = hijriMinYear; i <= hijriMaxYear; i++)
                        (i, app.num(i)),
                    ],
                    (v) => setState(() => hy = v),
                    key: const Key('conv-hy'),
                  ),
                ],
              ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              decoration: BoxDecoration(
                color: c.goldSoft.withValues(alpha: .6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(small, style: TextStyle(color: c.muted, fontSize: 13)),
                  Text(
                    big,
                    key: const Key('conv-result'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: fTitle,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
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
