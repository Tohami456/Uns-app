import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/content.dart';
import '../data/day_cycle.dart';
import '../data/specials.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../state/stats.dart';
import '../ui/line_icon.dart';
import '../ui/theme.dart';
import 'awrad.dart';
import 'calendar.dart';
import 'mawlid.dart';
import 'media.dart';
import 'more.dart';
import 'muhasaba.dart';
import 'nusus_card.dart';
import 'occasions.dart';
import 'reader.dart';
import 'quran.dart';
import 'specials.dart';
import 'tasks.dart';
import 'times.dart';
import 'wafa.dart';

String fmtCountdown(AppState app, Duration d) {
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  String two(int x) => x.toString().padLeft(2, '0');
  return app.num('${two(h)}:${two(m)}:${two(s)}');
}

String dateLine(AppState app, DateTime now) {
  final h = hijriOf(now, app.prefs.hijriAdjust);
  return '${weekdays[now.weekday - 1]}، ${app.num(h.d)} ${h.monthName} ${app.num(h.y)}هـ، '
      '${app.num(now.day)} ${gregMonths[now.month - 1]} ${app.num(now.year)}م';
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
    final day = app.times.forDay(now);
    final cur = currentCycleWird(
      app.times.currentSlot(now),
      (w) => app.cyclePct(w) >= 1,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _Header(now: now),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ورد الوقت يُفتح من دائرته المتوهجة في الترويسة، فلا بطاقة له هنا.
                    // الترتيب كما اختاره المستخدم: النص، الخدمات، أوراد اليوم، مهام اليوم، المسيد.
                    // (بطاقة التقويم حُذفت: التقويم والمواقيت في أزرار الخدمات.)
                    const SizedBox(height: 14),
                    NususCard(now: now),
                    const SizedBox(height: 14),
                    const _Services(),
                    const SecTitle('أوراد اليوم'),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final w in dayList)
                            _GroupTile(
                              group: w,
                              time: day.startOf(w.slot),
                              current: w == cur,
                            ),
                        ],
                      ),
                    ),
                    const TodayTasks(),
                    // الكتب والصوتيات والمرئيات أيقونات مباشرة بلا عنوان ولا تصنيف.
                    const SizedBox(height: 20),
                    const _Realm(),
                    const SizedBox(height: 18),
                    const _ClosingDua(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final DateTime now;
  const _Header({required this.now});

  /// هامش محتوى الترويسة من الجانبين.
  static const _side = EdgeInsets.symmetric(horizontal: 20);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final np = app.times.nextPrayer(now);
    final occ = occasionsOf(hijriOf(now, app.prefs.hijriAdjust));
    const soft = Color(0xFFE4F3EB);

    return GreenPanel(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 10, 0, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: _side,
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
                    '${app.prefs.placeName}، ${dateLine(app, now)}',
                    style: const TextStyle(color: soft, fontSize: 12),
                  ),
                  if (occ.isNotEmpty)
                    Text(
                      occ.join(' · '),
                      style: TextStyle(color: c.lite, fontSize: 13),
                    ),
                  const SizedBox(height: 10),
                  NextOccasionChip(now: now),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // الشريط وحده يمتد إلى حافتي الشاشة.
            _CycleStrip(now: now),
            Padding(
              padding: _side,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ملخص الدوائر تحتها مباشرة، ثم الصلاة القادمة.
                  const SizedBox(height: 2),
                  _DayProgress(now: now),
                  Divider(
                    color: Colors.white.withValues(alpha: .2),
                    height: 18,
                  ),
                  // سطر الصلاة القادمة كله بالخط الأميري.
                  if (np != null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${prayerNames[np.key]} ${app.fmtTime(np.time)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: fTitle,
                              fontSize: 24,
                              height: 1.4,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Text(
                          'بعد ',
                          style: TextStyle(
                            color: soft,
                            fontFamily: fTitle,
                            fontSize: 16,
                            height: 1.4,
                          ),
                        ),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            fmtCountdown(app, np.time.difference(now)),
                            style: TextStyle(
                              color: c.lite,
                              fontFamily: fTitle,
                              fontSize: 21,
                              height: 1.4,
                              fontWeight: FontWeight.w700,
                            ),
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

/// ما حان من الأوراد الإضافية، ثم تقدّم ورد اليوم تحت الدوائر: خط ذهبي، ثم نسبته، ثم «وفائي» مصغّرًا.
class _DayProgress extends StatelessWidget {
  final DateTime now;
  const _DayProgress({required this.now});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final v = app.dayPct(now);
    // بلا تقريب إلى أعلى، فلا تظهر المئة إلا عند التمام.
    final pct = '${app.num((v * 100 + 1e-6).floor())}٪';
    final line = Row(
      children: [
        Expanded(
          child: Semantics(
            label: 'ورد اليوم',
            value: pct,
            child: ExcludeSemantics(
              child: Row(
                children: [
                  Expanded(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: v),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOut,
                      builder: (_, t, _) => CustomPaint(
                        size: const Size.fromHeight(8),
                        painter: GoldLinePainter(t),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    pct,
                    key: const Key('day-pct'),
                    style: TextStyle(
                      color: c.lite,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Semantics(
          button: true,
          label: 'وفائي، إنجاز آخر سبعة أيام',
          child: InkWell(
            key: const Key('home-wafa'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => push(context, const Scaffold(body: WafaScreen())),
            child: ExcludeSemantics(
              child: SizedBox(
                width: 56,
                height: 48,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(40, 22),
                      painter: MiniWafaPainter([
                        for (final d in lastDays(now)) app.dayPct(d),
                      ]),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'وفائي',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
    final specials = specialsNow(app, now);
    if (specials.isEmpty) return line;
    return Column(children: [SpecialBar(specials), line]);
  }
}

/// خط ذهبي يمتلئ من اليمين، فاتح في أوله ويزداد عمقًا إلى اليسار.
/// التدرج على طول الخط كله، فيعمق اللون كلما تقدّم الورد.
class GoldLinePainter extends CustomPainter {
  final double value;
  const GoldLinePainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    final all = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(all, r),
      Paint()..color = Colors.white.withValues(alpha: .2),
    );
    if (value <= 0) return;
    // لا يقل المملوء عن دائرة، ليظهر أول التقدم.
    final w = (size.width * value).clamp(size.height, size.width);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(size.width - w, 0, size.width, size.height),
        r,
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [Color(0xFFFFF0B8), Color(0xFFE3B23C), Color(0xFFB87A14)],
        ).createShader(all),
    );
  }

  @override
  bool shouldRepaint(GoldLinePainter old) => old.value != value;
}

/// «وفائي» مصغّرًا: عمود لكل يوم من آخر سبعة، من اليمين (الأقدم) إلى اليوم.
class MiniWafaPainter extends CustomPainter {
  final List<double> days;
  const MiniWafaPainter(this.days);

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / days.length, w = step - 2;
    for (final (i, v) in days.indexed) {
      final x = size.width - (i + 1) * step + 1;
      RRect bar(double h) => RRect.fromRectAndRadius(
        Rect.fromLTWH(x, size.height - h, w, h),
        const Radius.circular(1.5),
      );
      canvas.drawRRect(
        bar(size.height),
        Paint()..color = Colors.white.withValues(alpha: .16),
      );
      if (v <= 0) continue;
      canvas.drawRRect(
        bar((size.height * v).clamp(2, size.height)),
        Paint()
          ..color = i == days.length - 1
              ? const Color(0xFFFFE08A)
              : const Color(0xFFE3B23C),
      );
    }
  }

  @override
  bool shouldRepaint(MiniWafaPainter old) {
    for (var i = 0; i < days.length; i++) {
      if (old.days[i] != days[i]) return true;
    }
    return false;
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

  /// هامش طرفي الشريط، وفيه تتلاشى الدوائر عند حافتي الشاشة.
  static const _edge = 20.0;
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
      final x = _edge + i * (_w + _gap) - (p.viewportDimension - _w) / 2;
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
    final ci = dayList.indexOf(cur);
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
      child: _EdgeFade(
        width: _edge,
        child: ListView.separated(
          controller: _ctl,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: _edge),
          itemCount: dayList.length,
          separatorBuilder: (_, _) => const SizedBox(width: _gap),
          itemBuilder: (context, i) {
            final w = dayList[i];
            final pct = app.cyclePct(w);
            final isCur = i == ci;
            final full = pct >= 1;
            return SizedBox(
              width: _w,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  final page = groupPage(app, w);
                  if (page != null) push(context, page);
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
                                  color: full
                                      ? const Color(0xFF8FE3B0)
                                      : c.lite,
                                  backgroundColor: Colors.white.withValues(
                                    alpha: .18,
                                  ),
                                ),
                              ),
                              if (w.open)
                                const CustomPaint(
                                  size: Size(38, 38),
                                  painter: GreenDomePainter(),
                                )
                              else
                                Text(
                                  app
                                      .fmtTime(day.startOf(w.slot))
                                      .split(' ')
                                      .first,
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
      ),
    );
  }
}

/// يُلاشي طرفي ما تحته تدريجيًا بعرض [width]، فلا يظهر كأنه مقصوص.
class _EdgeFade extends StatelessWidget {
  final double width;
  final Widget child;
  const _EdgeFade({required this.width, required this.child});

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (r) {
      final f = width / r.width;
      return LinearGradient(
        colors: const [
          Colors.transparent,
          Colors.black,
          Colors.black,
          Colors.transparent,
        ],
        stops: [0, f, 1 - f, 1],
      ).createShader(r);
    },
    child: child,
  );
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
  const _Tile(this.icon, this.label, this.onTap);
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
              LineIcon(icon, size: 26, color: c.greenText),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: fTitle,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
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
    // الأيقونات كلها ظاهرة؛ ما لا محتوى فيه يفتح «قريبًا بإذن الله».
    final tiles = [
      ...bookTiles(context),
      ...mediaTiles(context, app),
      LibraryTile(
        icon: Ic.news,
        title: 'أخبار المسيد',
        subtitle: 'جديد المسيد',
        onTap: () => push(
          context,
          hasNews(app.content)
              ? const NewsScreen()
              : const ComingSoonScreen('أخبار المسيد'),
        ),
      ),
      sanadTile(context),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TileGrid(children: tiles),
        if (news.isNotEmpty) ...[
          const SizedBox(height: 10),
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

/// الخدمات في شبكة من صفين، ثلاثٌ في كل صف.
class _Services extends StatelessWidget {
  const _Services();
  @override
  Widget build(BuildContext context) {
    Widget row(List<_Tile> tiles) => Row(
      children: [
        for (final (i, t) in tiles.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: t),
        ],
      ],
    );
    return Column(
      children: [
        row([
          _Tile(
            Ic.compass,
            'القبلة',
            () => push(context, const BarePage('القبلة', QiblaScreen())),
          ),
          _Tile(
            Ic.calendar,
            'التقويم',
            () => push(context, const BarePage('التقويم', CalendarScreen())),
          ),
          _Tile(
            Ic.clock,
            'مواقيت الصلاة',
            () => push(
              context,
              const BarePage('مواقيت الصلاة', PrayerTimesScreen()),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        row([
          _Tile(Ic.mosque, 'المساجد', () => openNearbyMosques(context)),
          _Tile(Ic.tasks, 'المهام', () => push(context, const TasksScreen())),
          _Tile(
            Ic.bell,
            'التنبيهات',
            () => push(context, const RemindersScreen()),
          ),
        ]),
      ],
    );
  }
}

/// مجموعة في «أوراد اليوم»: عنوانها ووقتها وما اكتمل منها، وبالنقر تنسدل أورادها.
class _GroupTile extends StatefulWidget {
  final CycleWird group;
  final DateTime time;
  final bool current;
  const _GroupTile({
    required this.group,
    required this.time,
    required this.current,
  });
  @override
  State<_GroupTile> createState() => _GroupTileState();
}

class _GroupTileState extends State<_GroupTile> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final w = widget.group, current = widget.current;
    final stat = app.groupStat(w);
    final done = stat.total > 0 && stat.done >= stat.total;
    final items = w.entriesOn();
    final single = items.length == 1 && !items.first.manual;
    return Container(
      decoration: BoxDecoration(
        color: current ? c.goldSoft.withValues(alpha: .6) : null,
        border: Border(bottom: BorderSide(color: c.line.withValues(alpha: .6))),
      ),
      child: Column(
        children: [
          InkWell(
            key: Key('group-${w.key}'),
            // مجموعة من ورد واحد تُفتح مباشرة، وغيرها تنسدل أورادها.
            onTap: single
                ? () {
                    final secs = w.sections(app.book);
                    if (secs.isEmpty) return;
                    openReader(context, secs.first, group: w);
                  }
                : () => setState(() => open = !open),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                      w.title,
                      style: const TextStyle(
                        fontFamily: fTitle,
                        fontSize: 17.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  // الصلاة على النبي ﷺ مفتوحة بلا وقت محدد.
                  if (!w.open)
                    Text(
                      app.fmtTime(widget.time),
                      style: TextStyle(color: c.muted, fontSize: 13),
                    ),
                  Icon(
                    single
                        ? Icons.chevron_left
                        : open
                        ? Icons.expand_less
                        : Icons.expand_more,
                    color: c.muted,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            child: !open || single
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(30, 0, 8, 8),
                    child: Column(
                      children: [
                        for (final e in items) _EntryRow(group: w, entry: e),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// ورد داخل مجموعة: يُفتح أول ما لم يكتمل من أقسامه.
class _EntryRow extends StatelessWidget {
  final CycleWird group;
  final CycleEntry entry;
  const _EntryRow({required this.group, required this.entry});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final secs = group.entrySections(app.book, entry);
    final done = app.entryDone(group, entry);
    final pct = secs.isEmpty
        ? 0.0
        : secs
                  .map((s) => app.isDone(s) ? 1.0 : app.pct(s))
                  .reduce((a, b) => a + b) /
              secs.length;
    final toggle = entry.manual ? () => app.toggleEntry(group, entry) : null;
    final mawlid = entry.mawlid;
    final VoidCallback? open = mawlid != null
        ? () => openMawlid(context, mawlid)
        : entry.surah != null
        ? () => openSurah(context, entry.surah!)
        : entry == group.closing
        ? () => push(context, ClosingEntryScreen(group: group, entry: entry))
        : entry.manual
        ? toggle
        : secs.isEmpty
        ? null
        : () => openReader(
            context,
            secs.firstWhere((s) => !app.isDone(s), orElse: () => secs.first),
            group: group,
          );
    final tag = (entry.when?.tag.isEmpty ?? true) ? null : entry.when!.tag;
    return InkWell(
      key: Key('entry-${group.key}-${entry.label}'),
      borderRadius: BorderRadius.circular(10),
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        child: Row(
          children: [
            // البند اليدوي تُوضع علامته بلمس الدائرة؛ أما السورة فتُفتح
            // لتُقرأ، وعلامتها زر «أتممتُ» في آخرها، ولمسها بعدها يرفعها.
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: entry.surah != null && !done ? open : toggle,
              child: Icon(
                done ? Icons.check_circle : Icons.radio_button_unchecked,
                size: entry.manual ? 20 : 16,
                color: done ? c.done : c.muted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: entry.titleOn(DateTime.now()),
                  children: [
                    if (tag != null) ...[
                      const TextSpan(text: '  '),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Icon(
                          Icons.star_rounded,
                          size: 14,
                          color: c.gold,
                        ),
                      ),
                      TextSpan(
                        text: ' $tag',
                        style: TextStyle(
                          color: c.gold,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
                style: const TextStyle(
                  fontFamily: fTitle,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (!done && pct > 0)
              Text(
                '${app.num((pct * 100 + 1e-6).floor())}٪',
                style: TextStyle(color: c.muted, fontSize: 12),
              ),
            if (open != toggle)
              Icon(Icons.chevron_left, color: c.muted, size: 20),
          ],
        ),
      ),
    );
  }
}

/// القبة الخضراء (المسجد النبوي) رمزًا مختصرًا لدائرة الصلاة على النبي ﷺ.
class GreenDomePainter extends CustomPainter {
  const GreenDomePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    const gold = Color(0xFFE8C46A);
    // الرقبة المثمنة بنوافذ مقوسة
    final drum = Rect.fromLTWH(w * .27, h * .6, w * .46, h * .22);
    canvas.drawRect(drum, Paint()..color = const Color(0xFF1F7A45));
    final win = Paint()..color = const Color(0xFFBFE8CF);
    for (final x in [.36, .5, .64]) {
      final r = Rect.fromLTWH(w * (x - .035), h * .65, w * .07, h * .12);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          r,
          topLeft: Radius.circular(w * .035),
          topRight: Radius.circular(w * .035),
        ),
        win,
      );
    }
    // إفريز
    canvas.drawRect(
      Rect.fromLTWH(w * .22, h * .57, w * .56, h * .045),
      Paint()..color = const Color(0xFF2E9E5B),
    );
    // القبة المدببة
    final dome = Path()
      ..moveTo(w * .25, h * .58)
      ..cubicTo(w * .12, h * .4, w * .36, h * .3, w * .5, h * .2)
      ..cubicTo(w * .64, h * .3, w * .88, h * .4, w * .75, h * .58)
      ..close();
    canvas.drawPath(
      dome,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF5FD08C), Color(0xFF2E9E5B), Color(0xFF1B6E3E)],
          stops: [0, .45, 1],
        ).createShader(Rect.fromLTWH(w * .2, h * .2, w * .6, h * .4)),
    );
    // القاعدة
    canvas.drawRect(
      Rect.fromLTWH(w * .18, h * .82, w * .64, h * .06),
      Paint()..color = Colors.white.withValues(alpha: .85),
    );
    // السارية والهلال
    final g = Paint()
      ..color = gold
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * .5, h * .21), Offset(w * .5, h * .1), g);
    canvas.drawCircle(Offset(w * .5, h * .15), w * .03, g);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(w * .5, h * .06), radius: w * .05),
      .3,
      3.14 - .6,
      false,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant GreenDomePainter old) => false;
}

/// بيتان ختاميان في نهاية الرئيسية، على خلفية الرأس الخضراء ذاتها:
/// الشطر الأول على اليمين والثاني على اليسار، بلا فاصل.
const _gold = Color(0xFFFFC62B);

class _ClosingDua extends StatelessWidget {
  const _ClosingDua();

  @override
  Widget build(BuildContext context) {
    const base = TextStyle(
      fontFamily: fText,
      fontSize: 20,
      height: 1.95,
      color: Color(0xFFFFFFFF),
    );
    Widget half(List<InlineSpan> spans, AlignmentGeometry at, TextAlign a) =>
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: at,
            child: Text.rich(
              TextSpan(style: base, children: spans),
              textAlign: a,
            ),
          ),
        );
    Widget bayt(List<InlineSpan> r, List<InlineSpan> l) => Row(
      children: [
        half(r, AlignmentDirectional.centerStart, TextAlign.start),
        const SizedBox(width: 10),
        half(l, AlignmentDirectional.centerEnd, TextAlign.end),
      ],
    );
    return HeaderBackground(
      radius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 20, 12, 20),
        child: Column(
          children: [
            bayt(
              const [
                TextSpan(text: 'وَأَدِمْ لَنَا الْأَوْرَادَ فِي أَوْقَاتِهَا'),
              ],
              const [
                TextSpan(text: 'فَلَكَمْ بِفَضْلِكَ دَامَتِ الْأَوْرَادُ'),
              ],
            ),
            const SizedBox(height: 6),
            bayt(
              const [
                TextSpan(text: 'وَاجْعَلْ لَنَا '),
                // «أُنسًا» بلا سكون على النون، بوزن النص نفسه، بذهبي ناصع.
                TextSpan(
                  text: 'أُنسًا',
                  style: TextStyle(color: _gold),
                ),
                TextSpan(text: ' بِكُمْ لَا يَنْقَضِي'),
              ],
              const [TextSpan(text: 'حَتَّى يَجِيءَ الْوَقْتُ وَالْمِيعَادُ')],
            ),
          ],
        ),
      ),
    );
  }
}
