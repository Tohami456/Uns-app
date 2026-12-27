import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/categories.dart';
import '../data/day_cycle.dart';
import '../data/models.dart';
import '../services/speech.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import 'muhasaba.dart';

/// العدد الذي يتحوّل بعده العدّاد إلى عدّ تلقائي بضغطة واحدة (بطلب المستخدم).
const fastThreshold = 150;

/// مدة العدّ التلقائي بحسب ما بقي منه (من صفر إلى واحد)؛ متأنٍّ ليتابعه الذاكر.
Duration autoCountDuration(double remaining) =>
    Duration(milliseconds: (4000 + 18500 * remaining).round());

/// يفتح قسمًا. من «أوراد اليوم» تُمرَّر [group] فيُحسب الإنجاز لها ويتنقل «التالي» داخلها؛
/// والقسم المكرر المفتوح من غيرها يُحسب للمجموعة التي حان وقتها.
void openReader(BuildContext context, Section s, {CycleWird? group}) {
  final app = AppScope.read(context);
  final sec = group == null ? app.scoped(s) : s;
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ReaderScreen(section: sec, group: group),
    ),
  );
}

/// ما يُفتح من مجموعة: أول ما لم يكتمل منها، ومنه بندها الختامي؛ وإن اكتملت فأولها.
Widget? groupPage(AppState app, CycleWird w) {
  final secs = w.sections(app.book);
  if (secs.isEmpty) return null;
  final left = secs.where((s) => !app.isDone(s)).firstOrNull;
  final closing = w.closing;
  if (left == null && closing != null && !app.entryDone(w, closing)) {
    return ClosingEntryScreen(group: w, entry: closing);
  }
  return ReaderScreen(section: left ?? secs.first, group: w);
}

class ReaderScreen extends StatefulWidget {
  final Section section;

  /// المجموعة التي فُتح منها القسم في «أوراد اليوم»، إن وُجدت.
  final CycleWird? group;
  const ReaderScreen({super.key, required this.section, this.group});
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final keys = <String, GlobalKey>{};
  final _scroll = ScrollController();
  final _canGoDown = ValueNotifier<bool>(false);

  GlobalKey keyFor(String k) => keys.putIfAbsent(k, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    if (widget.section.slot == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.read(context).openedSection(widget.section);
    });
  }

  @override
  void dispose() {
    Speech.instance.stop();
    _scroll.dispose();
    _canGoDown.dispose();
    super.dispose();
  }

  void onCounterComplete(String key) {
    final app = AppScope.read(context);
    final s = widget.section;
    if (app.prefs.vibrate) HapticFeedback.heavyImpact();
    if (app.isDone(s)) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('اكتمل ${s.title}، تقبّل الله منك')),
        );
      return;
    }
    if (!app.prefs.autoAdvance) return;
    final ctx = keys[key]?.currentContext;
    if (ctx == null) return;
    Future.delayed(const Duration(milliseconds: 300), () {
      if (ctx.mounted) _revealWhatFollows(ctx);
    });
  }

  /// بعد تمام العدّ نرفع الذكر المكتمل إلى أعلى الشاشة ليظهر ما بعده مباشرة.
  /// لا نقفز إلى الذكر المعدود التالي، حتى لا يُتخطّى النص الذي بينهما.
  void _revealWhatFollows(BuildContext ctx) {
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !_scroll.hasClients) return;
    final pos = _scroll.position;
    final top = RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
    // نهاية الذكر المكتمل عند نحو ثلث الشاشة من أعلاها.
    final target = math.min(
      top + box.size.height - pos.viewportDimension * .3,
      pos.maxScrollExtent,
    );
    if (target <= pos.pixels) return; // لا رجوع إلى الخلف
    _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
    );
  }

  /// السهم الصغير: ينقل إلى الصفحة التالية مع إبقاء آخر الأسطر ظاهرة.
  void _pageDown() {
    final pos = _scroll.position;
    _scroll.animateTo(
      math.min(pos.pixels + pos.viewportDimension * .8, pos.maxScrollExtent),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  /// بعد «أتممتُ» ننزل إلى آخر الصفحة ليبقى «التالي» ظاهرًا فوق رسالة الإتمام.
  void _scrollToEnd() {
    // بعد الإطار التالي، لأن نص الزر يتغيّر عند الإتمام فقد يتغيّر طول الصفحة.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  /// الفقرة المتصلة تجمع أجزاء في نص واحد: مفتاح أولها -> مفتاح آخرها.
  final _flowEnd = <String, String>{};

  /// متى توقف التمرير حُفظ موضع القراءة. خط القراءة ينزل من أعلى الشاشة عند
  /// أول الورد إلى أسفلها عند آخره، فلا يُحسب ما ظهر أول الفتح ولا يضيع آخر النص.
  bool _onScroll(ScrollNotification n) {
    if (n is ScrollUpdateNotification) return _watch(n.metrics);
    // خارج الإشعار: قد يأتي أثناء بناء الشاشة.
    if (n is ScrollEndNotification && widget.section.kind == 'wird') {
      Future.microtask(_saveReadPosition);
    }
    return false;
  }

  void _saveReadPosition() {
    if (!mounted || !_scroll.hasClients) return;
    final s = widget.section;
    final pos = _scroll.position;
    if (s.readLength == 0 || pos.maxScrollExtent <= 0) return;
    final px = pos.pixels.clamp(0.0, pos.maxScrollExtent);
    final line = px + pos.viewportDimension * px / pos.maxScrollExtent;
    var at = 0.0;
    for (final u in s.units) {
      final box = keys[u.key]?.currentContext?.findRenderObject();
      if (box is! RenderBox) continue;
      final top = RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
      if (line < top) break;
      final part = box.size.height == 0
          ? 1.0
          : math.min((line - top) / box.size.height, 1.0);
      final end = s.unitByKey[_flowEnd[u.key]]?.end ?? u.end;
      at = u.start + (end - u.start) * part;
      if (part < 1) break;
    }
    AppScope.read(context).setRead(s, at / s.readLength);
  }

  bool _watch(ScrollMetrics m) {
    _canGoDown.value = m.extentAfter > 24;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final s = widget.section;
    final fs = fontSteps[app.prefs.fontStep.clamp(0, 4)];
    final pct = app.pct(s);
    // كل ورد يمكن إتمامه، ولو لم يرتبط بوقت من أوقات اليوم.
    final isWird = s.kind == 'wird';
    final done = isWird && app.isDone(s);
    // فراغ آخر الصفحة: يسع رسالة «تقبّل الله منك» (ولو في سطرين) فلا تغطي الأزرار.
    final endSpace = isWird
        ? MediaQuery.viewPaddingOf(context).bottom +
              52 +
              MediaQuery.textScalerOf(context).scale(44)
        : 72.0;
    final g = widget.group;
    // بعد آخر أقسام المجموعة تأتي صفحة بندها الختامي (محاسبة النفس).
    CycleEntry? closing;
    final Section? next;
    if (g != null) {
      final l = g.sections(app.book);
      final i = l.indexWhere((x) => x.id == s.id);
      next = i >= 0 && i + 1 < l.length ? l[i + 1] : null;
      if (i == l.length - 1) closing = g.closing;
    } else if (s.id == 'siniyya') {
      // الذكر والدعاء بعدها قسمٌ قائم بنفسه (التهليل).
      next = app.scoped(app.book.sections.firstWhere((x) => x.id == 'tahlil'));
    } else {
      next = s.slot == null
          ? null
          : app.book.sections
                .skip(s.index + 1)
                .where((x) => x.slot != null)
                .map(app.scoped)
                .firstOrNull;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          app.num(s.title),
          style: TextStyle(fontSize: 17, color: c.lite),
        ),
        actions: [
          IconButton(
            tooltip: 'المفضلة',
            visualDensity: VisualDensity.compact,
            onPressed: () => app.toggleFavorite(s.id),
            icon: Icon(
              app.favorites.contains(s.id)
                  ? Icons.favorite
                  : Icons.favorite_border,
            ),
          ),
          IconButton(
            tooltip: 'حفظ',
            visualDensity: VisualDensity.compact,
            onPressed: () => app.toggleSaved(s.id),
            icon: Icon(
              app.saved.contains(s.id) ? Icons.bookmark : Icons.bookmark_border,
            ),
          ),
          if (isWird)
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Center(
                child: Text(
                  '${app.num((pct * 100).round())}٪',
                  style: TextStyle(color: c.lite, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
        bottom: s.slot != null && s.counters.isNotEmpty
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 3,
                  color: c.accent,
                  backgroundColor: c.surface2,
                ),
              )
            : null,
      ),
      body: Stack(
        children: [
          NotificationListener<ScrollMetricsNotification>(
            onNotification: (n) => _watch(n.metrics),
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: ListenableBuilder(
                listenable: Speech.instance,
                builder: (context, _) => SingleChildScrollView(
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(16, 8, 16, endSpace),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ArchHeader(
                        // بلا ذكر الوقت: بعض الأوراد يُقرأ في أكثر من وقت.
                        over: s.slot != null
                            ? null
                            : categoryTitleOf(s.id) ??
                                  (isWird ? 'أذكار وتحصين' : 'منظومات وأدعية'),
                        title: s.title,
                        under: s.author,
                      ),
                      if (s.items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Text(
                                'سيُضاف نص هذا القسم لاحقًا.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: c.muted),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      for (var ii = 0; ii < s.items.length; ii++)
                        _item(context, app, s, ii, fs),
                      if (isWird) ...[
                        const SizedBox(height: 22),
                        Center(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: done ? c.surface2 : c.green,
                              foregroundColor: done ? c.ink : Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 14,
                              ),
                            ),
                            onPressed: () {
                              app.markDone(s);
                              ScaffoldMessenger.of(context)
                                ..clearSnackBars()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'تقبّل الله منك · ${s.title}',
                                    ),
                                  ),
                                );
                              _scrollToEnd();
                            },
                            icon: const Icon(Icons.check),
                            label: Text(
                              done ? 'تمّ هذا الورد اليوم' : 'أتممتُ هذا الورد',
                            ),
                          ),
                        ),
                        if (next != null || closing != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Center(
                              child: OutlinedButton(
                                onPressed: () => Navigator.of(context)
                                    .pushReplacement(
                                      MaterialPageRoute(
                                        builder: (_) => next != null
                                            ? ReaderScreen(
                                                section: next,
                                                group: g,
                                              )
                                            : ClosingEntryScreen(
                                                group: g!,
                                                entry: closing!,
                                              ),
                                      ),
                                    ),
                                child: Text(
                                  'التالي: ${app.num(next?.title ?? closing!.label)}',
                                  style: const TextStyle(
                                    fontFamily: fUi,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Center(
                child: ValueListenableBuilder<bool>(
                  valueListenable: _canGoDown,
                  builder: (context, show, _) => show
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: IconButton(
                            tooltip: 'إلى أسفل',
                            onPressed: _pageDown,
                            style: IconButton.styleFrom(
                              backgroundColor: c.surface.withValues(alpha: .92),
                              foregroundColor: c.gold,
                              side: BorderSide(color: c.line),
                            ),
                            icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _item(
    BuildContext context,
    AppState app,
    Section s,
    int ii,
    double fs,
  ) {
    final it = s.items[ii];
    switch (it.type) {
      case ItemType.subheading:
        return Padding(
          padding: const EdgeInsets.fromLTRB(0, 22, 0, 6),
          child: ReadingSubheading(
            app.num(it.heading ?? ''),
            fontSize: fs * .95,
          ),
        );
      case ItemType.table:
        final c = context.c;
        return _Block(
          instruction: true,
          children: [
            if (it.heading != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  app.num(it.heading!),
                  style: TextStyle(
                    fontFamily: fUi,
                    fontSize: fs * .85,
                    fontWeight: FontWeight.w700,
                    color: c.gold,
                  ),
                ),
              ),
            for (final r in it.rows)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: c.line.withValues(alpha: .6)),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        app.num(r.$1),
                        style: TextStyle(fontFamily: fText, fontSize: fs * .9),
                      ),
                    ),
                    Text(
                      app.num('${r.$2}'),
                      style: TextStyle(
                        fontFamily: fUi,
                        fontSize: fs * .9,
                        fontWeight: FontWeight.w700,
                        color: c.rep,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      case ItemType.poem:
        return _Block(
          listen: _ListenButton(id: '${s.id}/$ii', text: it.speakText),
          children: [
            for (var vi = 0; vi < it.verses.length; vi++)
              _verse(context, app, s, ii, vi, fs),
          ],
        );
      case ItemType.intro:
        // تعريف الصيغة أو قصتها: بخط أصغر ومختلف قبل نصها، ولا يُقرأ صوتيًا.
        return _Block(
          instruction: true,
          children: [
            for (final p in it.parts)
              Text(
                app.num(p.text),
                textAlign: TextAlign.justify,
                style: TextStyle(
                  fontFamily: fUi,
                  fontSize: fs * .74,
                  height: 1.9,
                  color: context.c.muted,
                ),
              ),
          ],
        );
      case ItemType.instruction:
      case ItemType.text:
        final instr = it.type == ItemType.instruction;
        return _Block(
          instruction: instr,
          listen: instr
              ? null
              : _ListenButton(id: '${s.id}/$ii', text: it.speakText),
          children: [
            for (final run in flowRuns(
              it.parts,
              slotted: s.slot != null,
              joinVerses: s.id == 'hizb_aman',
            ))
              run.length == 1
                  ? _part(context, app, s, ii, run.first, fs, instr)
                  : _flow(context, app, s, ii, run, fs, instr),
          ],
        );
    }
  }

  /// أجزاء من [flowRuns] تُعرض فقرة واحدة يتصل نصها.
  Widget _flow(
    BuildContext context,
    AppState app,
    Section s,
    int ii,
    List<int> run,
    double fs,
    bool instr,
  ) {
    final c = context.c;
    final parts = s.items[ii].parts;
    final first = '$ii.${run.first}';
    _flowEnd[first] = '$ii.${run.last}';
    TextStyle style(WirdPart p) => TextStyle(
      fontFamily: p.quran ? fQuran : fText,
      fontSize: p.quran ? fs * 1.02 : fs,
      color: instr ? c.muted : c.reading,
    );
    return Column(
      key: keyFor(first),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            style: const TextStyle(height: 2.1),
            children: [
              for (final (k, pi) in run.indexed)
                TextSpan(
                  text: (k == 0 ? '' : ' ') + app.num(parts[pi].text.trim()),
                  style: style(parts[pi]),
                ),
            ],
          ),
          textAlign: TextAlign.justify,
        ),
      ],
    );
  }

  Widget _part(
    BuildContext context,
    AppState app,
    Section s,
    int ii,
    int pi,
    double fs,
    bool instr,
  ) {
    final c = context.c;
    final p = s.items[ii].parts[pi];
    if (p.isNote) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          app.num(p.text),
          style: TextStyle(
            fontFamily: fText,
            fontStyle: FontStyle.italic,
            color: c.gold,
            fontSize: fs * .82,
            height: 1.9,
          ),
        ),
      );
    }
    final key = '$ii.$pi';
    final base = TextStyle(
      fontFamily: p.quran ? fQuran : fText,
      fontSize: p.quran ? fs * 1.02 : fs,
      height: p.quran ? 2.2 : 2.0,
      color: instr ? c.muted : c.reading,
    );
    if (!p.counted || s.slot == null) {
      return Column(
        key: keyFor(key),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(app.num(p.text), style: base, textAlign: TextAlign.justify),
          if (p.raw != null)
            Text(
              app.num(p.raw!),
              style: TextStyle(
                fontFamily: fText,
                color: c.gold,
                fontSize: fs * .8,
              ),
            ),
        ],
      );
    }
    final done = app.countOf(s, key) >= p.count;
    // المكرر بُنّي، ويصير أخضر عند تمام عدده.
    final hi = base.copyWith(
      color: done ? c.done : c.rep,
      fontWeight: FontWeight.w700,
    );
    // تحويل الأرقام لا يغيّر طول النص، فيبقى موضع الجزء المكرر.
    final text = app.num(p.text);
    final InlineSpan span;
    if (p.repeatSpan != null) {
      final a = p.repeatSpan![0], b = p.repeatSpan![1];
      span = TextSpan(
        style: base,
        children: [
          TextSpan(text: text.substring(0, a)),
          TextSpan(text: text.substring(a, b), style: hi),
          TextSpan(text: text.substring(b)),
        ],
      );
    } else {
      span = TextSpan(text: text, style: hi);
    }
    return CounterBlock(
      key: keyFor(key),
      section: s,
      counterKey: key,
      target: p.count,
      raw: p.raw == null ? null : app.num(p.raw!),
      onComplete: () => onCounterComplete(key),
      child: Text.rich(span, textAlign: TextAlign.justify),
    );
  }

  Widget _verse(
    BuildContext context,
    AppState app,
    Section s,
    int ii,
    int vi,
    double fs,
  ) {
    final c = context.c;
    final v = s.items[ii].verses[vi];
    final key = '${ii}v$vi';
    final counted = v.counted && s.slot != null;
    final done = counted && app.countOf(s, key) >= v.count;
    final style = TextStyle(
      fontFamily: fText,
      fontSize: fs * .95,
      height: 2.0,
      color: counted ? (done ? c.done : c.rep) : c.reading,
      fontWeight: counted ? FontWeight.w700 : FontWeight.w400,
    );
    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        children: [
          for (var i = 0; i < v.halves.length; i++)
            Align(
              alignment: i == 0
                  ? AlignmentDirectional.centerStart
                  : AlignmentDirectional.centerEnd,
              child: Text(app.num(v.halves[i]), style: style),
            ),
        ],
      ),
    );
    if (!counted) return KeyedSubtree(key: keyFor(key), child: body);
    return CounterBlock(
      key: keyFor(key),
      section: s,
      counterKey: key,
      target: v.count,
      raw: '(${app.num(v.count)})',
      onComplete: () => onCounterComplete(key),
      child: body,
    );
  }
}

class _Block extends StatelessWidget {
  final List<Widget> children;
  final Widget? listen;
  final bool instruction;
  const _Block({required this.children, this.listen, this.instruction = false});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: instruction ? c.goldSoft.withValues(alpha: .35) : c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (listen != null)
            Align(alignment: AlignmentDirectional.centerStart, child: listen!),
          ...children,
        ],
      ),
    );
  }
}

class _ListenButton extends StatelessWidget {
  final String id;
  final String text;
  const _ListenButton({required this.id, required this.text});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final on = Speech.instance.speaking == id;
    return IconButton(
      tooltip: on ? 'إيقاف' : 'استمع',
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        backgroundColor: on ? c.green : c.goldSoft,
        foregroundColor: on ? Colors.white : c.gold,
      ),
      icon: Icon(on ? Icons.stop_rounded : Icons.play_arrow_rounded, size: 20),
      onPressed: () => Speech.instance.toggle(id, text),
    );
  }
}

/// ذكر معدود: الضغط عليه يزيد العدّ، وما فوق [fastThreshold] يُعدّ تلقائيًا بضغطة.
class CounterBlock extends StatefulWidget {
  final Section section;
  final String counterKey;
  final int target;
  final String? raw;
  final Widget child;
  final VoidCallback onComplete;
  const CounterBlock({
    super.key,
    required this.section,
    required this.counterKey,
    required this.target,
    required this.raw,
    required this.child,
    required this.onComplete,
  });
  @override
  State<CounterBlock> createState() => _CounterBlockState();
}

class _CounterBlockState extends State<CounterBlock>
    with SingleTickerProviderStateMixin {
  AnimationController? _run;
  int _from = 0;

  bool get fast => widget.target > fastThreshold;
  AppState? _app;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.read(context);
  }

  @override
  void dispose() {
    if (_run?.isAnimating ?? false) _app?.saveProgressNow();
    _run?.dispose();
    super.dispose();
  }

  void _tap() {
    final app = AppScope.read(context);
    final s = widget.section, k = widget.counterKey;
    final v = app.countOf(s, k);
    if (v >= widget.target) return;
    if (fast) {
      if (_run?.isAnimating ?? false) {
        _run!.stop();
        app.saveProgressNow();
        setState(() {});
        return;
      }
      _from = v;
      final remaining = (widget.target - v) / widget.target;
      _run?.dispose();
      _run =
          AnimationController(
              vsync: this,
              duration: autoCountDuration(remaining),
            )
            ..addListener(() {
              final n = (_from + (widget.target - _from) * _run!.value).round();
              if (n != app.countOf(s, k)) app.setCount(s, k, n, save: false);
            })
            ..addStatusListener((st) {
              if (st == AnimationStatus.completed) {
                app.setCount(s, k, widget.target);
                widget.onComplete();
                setState(() {});
              }
            })
            ..forward();
      setState(() {});
      return;
    }
    app.setCount(s, k, v + 1);
    if (v + 1 >= widget.target) {
      widget.onComplete();
    } else if (app.prefs.vibrate) {
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final v = app
        .countOf(widget.section, widget.counterKey)
        .clamp(0, widget.target);
    final done = v >= widget.target;
    final running = _run?.isAnimating ?? false;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _tap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 6, 0, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              widget.child,
              const SizedBox(height: 6),
              Row(
                children: [
                  IconButton(
                    tooltip: 'إعادة العدّ',
                    visualDensity: VisualDensity.compact,
                    onPressed: v == 0
                        ? null
                        : () {
                            _run?.stop();
                            app.resetCount(widget.section, widget.counterKey);
                          },
                    icon: Icon(Icons.replay, size: 20, color: c.muted),
                  ),
                  const SizedBox(width: 6),
                  AnimatedScale(
                    scale: running ? 1.06 : 1,
                    duration: const Duration(milliseconds: 300),
                    child: Ring(
                      value: v / widget.target,
                      size: 62,
                      color: done ? c.done : c.accent,
                      child: done
                          ? Icon(Icons.check, color: c.done)
                          : Text(
                              app.num(v),
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                                color: c.greenText,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${app.num(v)} / ${app.num(widget.target)}',
                          style: TextStyle(color: c.muted, fontSize: 12),
                        ),
                        if (widget.raw != null)
                          Text(
                            widget.raw!,
                            style: TextStyle(
                              fontFamily: fText,
                              color: c.gold,
                              fontSize: 14,
                            ),
                          ),
                        if (fast && !done)
                          Text(
                            running
                                ? 'اضغط للإيقاف المؤقت'
                                : 'اضغط مرة ويكتمل العدّ تلقائيًا',
                            style: TextStyle(color: c.muted, fontSize: 11),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
