import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import 'reader.dart';

String fmtCountdown(AppState app, Duration d) {
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  String two(int x) => x.toString().padLeft(2, '0');
  return app.num('${two(h)}:${two(m)}:${two(s)}');
}

String dateLine(AppState app, DateTime now) {
  final h = hijriOf(now, app.prefs.hijriAdjust);
  return '${weekdays[now.weekday - 1]} · ${app.num(h.d)} ${h.monthName} ${app.num(h.y)}هـ · '
      '${app.num(now.day)} ${gregMonths[now.month - 1]}';
}

class HomeScreen extends StatefulWidget {
  final void Function(int) onTab;
  const HomeScreen({super.key, required this.onTab});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Timer _t;
  DateTime now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(
      const Duration(seconds: 1),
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
    final np = app.times.nextPrayer(now);
    final cur = app.times.currentSlot(now);
    final st = app.times.forDay(now).slots;
    final h = hijriOf(now, app.prefs.hijriAdjust);
    final occ = occasionsOf(h);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            decoration: BoxDecoration(
              color: c.green,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(34),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: KhatamPainter(c.gold.withValues(alpha: .14)),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'أُنْس',
                              style: TextStyle(
                                fontFamily: fDisplay,
                                fontSize: 34,
                                color: c.greenInk,
                              ),
                            ),
                            const Spacer(),
                            Icon(Icons.place_outlined, size: 16, color: c.gold),
                            const SizedBox(width: 4),
                            Text(
                              app.prefs.placeName,
                              style: TextStyle(color: c.greenInk, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          dateLine(app, now),
                          style: TextStyle(
                            color: c.greenInk.withValues(alpha: .85),
                            fontSize: 13,
                          ),
                        ),
                        if (occ.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              occ.join(' · '),
                              style: TextStyle(color: c.gold, fontSize: 13),
                            ),
                          ),
                        const SizedBox(height: 18),
                        if (np != null) ...[
                          Text(
                            'الصلاة القادمة: ${prayerNames[np.key]} ${app.fmtTime(np.time)}',
                            style: TextStyle(color: c.greenInk, fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              fmtCountdown(app, np.time.difference(now)),
                              style: TextStyle(
                                color: c.gold,
                                fontSize: 30,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.list(
            children: [
              const SecTitle('وِرد الوقت'),
              _NowCard(slot: cur),
              const SecTitle('أوراد اليوم'),
              Card(
                child: Column(
                  children: [
                    for (final k in slotOrder)
                      _SlotRow(slot: k, time: st[k]!, current: k == cur),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ],
    );
  }
}

class _NowCard extends StatelessWidget {
  final String slot;
  const _NowCard({required this.slot});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final secs = app.book.bySlot(slot);
    final stat = app.slotStat(slot);
    final next = secs.firstWhere(
      (s) => !app.isDone(s),
      orElse: () => secs.first,
    );
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openReader(context, next),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Ring(
                value: stat.total == 0 ? 0 : stat.done / stat.total,
                child: Text(
                  '${app.num(stat.done)}/${app.num(stat.total)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'وِرد ${app.book.slotName(slot)}',
                      style: const TextStyle(
                        fontFamily: fText,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      slotHint[slot] ?? '',
                      style: TextStyle(color: c.muted, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      stat.done >= stat.total
                          ? 'أتممتَ أوراد هذا الوقت، تقبّل الله'
                          : 'التالي: ${next.title}',
                      style: TextStyle(
                        color: c.gold,
                        fontFamily: fText,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotRow extends StatelessWidget {
  final String slot;
  final DateTime time;
  final bool current;
  const _SlotRow({
    required this.slot,
    required this.time,
    required this.current,
  });
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final stat = app.slotStat(slot);
    final done = stat.total > 0 && stat.done >= stat.total;
    return InkWell(
      onTap: () {
        final secs = app.book.bySlot(slot);
        if (secs.isEmpty) return;
        openReader(
          context,
          secs.firstWhere((s) => !app.isDone(s), orElse: () => secs.first),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: current ? c.goldSoft.withValues(alpha: .6) : null,
          border: Border(
            bottom: BorderSide(color: c.line.withValues(alpha: .6)),
          ),
        ),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle : Icons.circle_outlined,
              size: 20,
              color: done ? c.done : (current ? c.gold : c.line),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                app.book.slotName(slot),
                style: TextStyle(
                  fontFamily: fText,
                  fontSize: 18,
                  fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
            Text(
              '${app.num(stat.done)}/${app.num(stat.total)}',
              style: TextStyle(color: c.muted, fontSize: 12),
            ),
            const SizedBox(width: 12),
            Text(
              app.fmtTime(time),
              style: TextStyle(
                color: c.muted,
                fontSize: 13,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
