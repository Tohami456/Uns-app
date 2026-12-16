import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/content.dart';
import '../data/day_cycle.dart';
import '../data/models.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/line_icon.dart';
import '../ui/theme.dart';
import 'home_calendar.dart';
import 'media.dart';
import 'more.dart';
import 'nusus_card.dart';
import 'occasions.dart';
import 'reader.dart';
import 'times.dart';
import 'wafa.dart';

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
    final cur = app.times.currentSlot(now);
    final st = app.times.forDay(now).slots;

    return Stack(
      children: [
        Positioned.fill(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 64),
            children: [
              _Header(now: now),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // الورد أولًا: هو غاية التطبيق، ثم ما يعين عليه، ثم أخبار المسيد.
                    const SizedBox(height: 14),
                    _Continue(slot: cur),
                    const SizedBox(height: 12),
                    NususCard(now: now),
                    const SecTitle('أوراد اليوم'),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final k in slotOrder)
                            _SlotRow(slot: k, time: st[k]!, current: k == cur),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const _Services(),
                    if (realmHasContent(app.content)) ...[
                      const SecTitle('من رحاب المسيد'),
                      const _Realm(),
                    ],
                    const SecTitle('التقويم'),
                    const HomeCalendar(),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Positioned(left: 16, bottom: 14, child: _SettingsButton()),
      ],
    );
  }
}

/// زر الإعدادات العائم أسفل يسار الصفحة الأولى.
class _SettingsButton extends StatelessWidget {
  const _SettingsButton();
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tooltip(
      message: 'الإعدادات والمزيد',
      child: Material(
        color: c.green,
        shape: CircleBorder(side: BorderSide(color: c.lite, width: 1.5)),
        elevation: 4,
        shadowColor: Colors.black45,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => push(context, const MoreScreen()),
          child: SizedBox(
            width: 50,
            height: 50,
            child: Icon(Icons.settings_rounded, color: c.lite, size: 26),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final DateTime now;
  const _Header({required this.now});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final np = app.times.nextPrayer(now);
    final occ = occasionsOf(hijriOf(now, app.prefs.hijriAdjust));
    final done = dayCycle.where((w) => app.cyclePct(w) >= 1).length;
    const soft = Color(0xFFE4F3EB);

    return GreenPanel(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const WordLogo(height: 76),
                const Spacer(),
                const TariqaName(width: 170),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${app.prefs.placeName} · ${dateLine(app, now)}',
              style: const TextStyle(color: soft, fontSize: 12),
            ),
            if (occ.isNotEmpty)
              Text(
                occ.join(' · '),
                style: TextStyle(color: c.lite, fontSize: 13),
              ),
            const SizedBox(height: 10),
            NextOccasionChip(now: now),
            const SizedBox(height: 14),
            _CycleStrip(now: now),
            Divider(color: Colors.white.withValues(alpha: .2), height: 26),
            if (np != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${prayerNames[np.key]} ${app.fmtTime(np.time)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Text(
                    'بعد ',
                    style: TextStyle(color: soft, fontSize: 13),
                  ),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      fmtCountdown(app, np.time.difference(now)),
                      style: TextStyle(
                        color: c.lite,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < dayCycle.length; i++)
                      Container(
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.only(left: 4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < done
                              ? null
                              : Colors.white.withValues(alpha: .22),
                          gradient: i < done ? beadGradient : null,
                        ),
                      ),
                  ],
                ),
                Text(
                  'وردي اليوم: ${app.num(done)} من ${app.num(dayCycle.length)}',
                  style: TextStyle(color: c.lite, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// شريط أوراد اليوم والليلة: يبدأ من الظهر، يتحرك يمينًا ويسارًا،
/// ويُظهر الورد الذي حان وقته عند فتح الصفحة بوقت أكبر وبلون ذهبي.
/// حول كل وقت دائرة يمتلئ لونها بنسبة إتمامه.
class _CycleStrip extends StatefulWidget {
  final DateTime now;
  const _CycleStrip({required this.now});
  @override
  State<_CycleStrip> createState() => _CycleStripState();
}

class _CycleStripState extends State<_CycleStrip>
    with SingleTickerProviderStateMixin {
  static const _w = 84.0, _gap = 6.0;
  final _ctl = ScrollController();
  bool _placed = false;

  /// نبض ذهبي هادئ حول ورد الوقت ما دام لم يكتمل، يدعو إلى النقر للبدء.
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void dispose() {
    _pulse.dispose();
    _ctl.dispose();
    super.dispose();
  }

  void _showCurrent(int i) {
    if (_placed) return;
    _placed = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_ctl.hasClients) return;
      final p = _ctl.position;
      final x = i * (_w + _gap) - (p.viewportDimension - _w) / 2;
      _ctl.jumpTo(x.clamp(p.minScrollExtent, p.maxScrollExtent));
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final day = app.times.forDay(widget.now);
    final cur = currentCycleWird(
      app.times.currentSlot(widget.now),
      (w) => app.cyclePct(w) >= 1,
    );
    final ci = dayCycle.indexOf(cur);
    _showCurrent(ci);
    final pulse =
        app.cyclePct(cur) < 1 && !MediaQuery.disableAnimationsOf(context);
    if (pulse && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!pulse && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }

    return SizedBox(
      height: 118,
      child: ListView.separated(
        controller: _ctl,
        scrollDirection: Axis.horizontal,
        itemCount: dayCycle.length,
        separatorBuilder: (_, _) => const SizedBox(width: _gap),
        itemBuilder: (context, i) {
          final w = dayCycle[i];
          final pct = app.cyclePct(w);
          final isCur = i == ci;
          final full = pct >= 1;
          return SizedBox(
            width: _w,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                final secs = w.sections(app.book);
                if (secs.isEmpty) return;
                openReader(
                  context,
                  secs.firstWhere(
                    (s) => !app.isDone(s),
                    orElse: () => secs.first,
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 9, 4, 2),
                child: Column(
                  children: [
                    _Glow(
                      on: isCur && !full,
                      anim: _pulse,
                      color: c.accent,
                      child: SizedBox(
                        width: 62,
                        height: 62,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox.expand(
                              child: CircularProgressIndicator(
                                value: pct,
                                strokeWidth: 4.5,
                                strokeCap: StrokeCap.round,
                                color: full ? const Color(0xFF8FE3B0) : c.lite,
                                backgroundColor: Colors.white.withValues(
                                  alpha: .18,
                                ),
                              ),
                            ),
                            Text(
                              app.fmtTime(day.startOf(w.slot)).split(' ').first,
                              style: TextStyle(
                                color: isCur ? c.lite : Colors.white,
                                fontSize: isCur ? 17 : 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      w.label,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// هالة ذهبية تنبض حول دائرة ورد الوقت.
class _Glow extends StatelessWidget {
  final bool on;
  final Animation<double> anim;
  final Color color;
  final Widget child;
  const _Glow({
    required this.on,
    required this.anim,
    required this.color,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!on) return child;
    return AnimatedBuilder(
      animation: anim,
      child: child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(anim.value);
        return DecoratedBox(
          key: const Key('current-wird-glow'),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: color.withValues(alpha: .45 + .55 * t),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: .25 + .45 * t),
                blurRadius: 3 + 5 * t,
                spreadRadius: .5 + 1.5 * t,
              ),
            ],
          ),
          child: child,
        );
      },
    );
  }
}

/// بطاقة صغيرة بأيقونة وعنوان.
class _Tile extends StatelessWidget {
  final String icon, label;
  final VoidCallback onTap;
  final bool filled;
  const _Tile(this.icon, this.label, this.onTap, {this.filled = false});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Column(
            children: [
              if (filled)
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: headerGradient(c),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: LineIcon(icon, color: c.lite),
                )
              else
                LineIcon(icon, size: 26, color: c.greenText),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: fTitle,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Realm extends StatelessWidget {
  const _Realm();
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final news = app.content.news;
    Widget tile(String icon, String label, Widget page) => Expanded(
      child: _Tile(icon, label, () => push(context, page), filled: true),
    );
    // لا يظهر قسم ليس فيه شيء منشور، ويظهر وحده عند أول نشر.
    final tiles = [
      if (hasLessons(app.content))
        tile(Ic.mic, 'الدروس', const LessonsScreen()),
      if (app.content.sama.isNotEmpty)
        tile(Ic.wave, 'السماع', const SamaScreen()),
      if (news.isNotEmpty) tile(Ic.news, 'أخبار المسيد', const NewsScreen()),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              tiles[i],
            ],
          ],
        ),
        if (news.isNotEmpty) ...[
          const SizedBox(height: 8),
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => push(context, NewsDetailScreen(item: news.first)),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: c.accent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'جديد',
                        style: TextStyle(
                          color: Color(0xFF3A2200),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        app.num(news.first.title),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Icon(Icons.chevron_left, color: c.muted),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Services extends StatelessWidget {
  const _Services();
  @override
  Widget build(BuildContext context) {
    Widget tile(String icon, String label, VoidCallback onTap) =>
        Expanded(child: _Tile(icon, label, onTap));
    return Row(
      children: [
        tile(
          Ic.compass,
          'القبلة',
          () =>
              push(context, const BarePage('القبلة والمواقيت', TimesScreen())),
        ),
        const SizedBox(width: 10),
        tile(
          Ic.calendar,
          'المناسبات',
          () => push(context, const OccasionsScreen()),
        ),
        const SizedBox(width: 10),
        tile(Ic.bell, 'التذكير', () => push(context, const RemindersScreen())),
        const SizedBox(width: 10),
        tile(
          Ic.wafa,
          'وفائي',
          () => push(context, const Scaffold(body: WafaScreen())),
        ),
      ],
    );
  }
}

/// «تابع من حيث توقفت»: آخر ورد فُتح ولم يكتمل، وإلا ورد الوقت.
class _Continue extends StatelessWidget {
  final String slot;
  const _Continue({required this.slot});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final Section? last = app.book.sections
        .where((s) => s.id == app.lastRead && s.slot != null)
        .firstOrNull;
    final resume = last != null && !app.isDone(last) ? last : null;
    final now = app.book.bySlot(slot);
    final s =
        resume ??
        now.firstWhere((s) => !app.isDone(s), orElse: () => now.first);
    return FeatureCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    resume != null
                        ? 'تابع من حيث توقفت'
                        : 'وِرد الوقت · ${app.book.slotName(slot)}',
                    style: TextStyle(
                      color: c.greenInk.withValues(alpha: .85),
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    s.title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: c.lite,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: app.pct(s),
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                    color: c.accent,
                    backgroundColor: Colors.white.withValues(alpha: .18),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.accent,
                foregroundColor: const Color(0xFF2E1E00),
                textStyle: const TextStyle(
                  fontFamily: fUi,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => openReader(context, s),
              child: Text(resume != null ? 'متابعة' : 'ابدأ'),
            ),
          ],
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
              color: done ? c.done : (current ? c.accent : c.muted),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                app.book.slotName(slot),
                style: TextStyle(
                  fontSize: 15,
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
              style: TextStyle(color: c.muted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
