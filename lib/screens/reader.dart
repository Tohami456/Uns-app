import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../services/speech.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

/// العدد الذي يتحوّل بعده العدّاد إلى عدّ تلقائي بضغطة واحدة (بطلب المستخدم).
const fastThreshold = 150;

void openReader(BuildContext context, Section s) {
  Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => ReaderScreen(section: s)));
}

class ReaderScreen extends StatefulWidget {
  final Section section;
  const ReaderScreen({super.key, required this.section});
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final keys = <String, GlobalKey>{};

  GlobalKey keyFor(String k) => keys.putIfAbsent(k, GlobalKey.new);

  @override
  void dispose() {
    Speech.instance.stop();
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
    final idx = s.counters.indexWhere((c) => c.key == key);
    for (final nx in s.counters.skip(idx + 1)) {
      if (app.countOf(s, nx.key) < nx.target) {
        final ctx = keys[nx.key]?.currentContext;
        if (ctx != null) {
          Future.delayed(const Duration(milliseconds: 300), () {
            if (ctx.mounted) {
              Scrollable.ensureVisible(
                ctx,
                alignment: .35,
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOut,
              );
            }
          });
        }
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final s = widget.section;
    final fs = fontSteps[app.prefs.fontStep.clamp(0, 4)];
    final pct = app.pct(s);
    final done = s.slot != null && app.isDone(s);
    final next = s.slot == null
        ? null
        : app.book.sections
              .skip(s.index + 1)
              .where((x) => x.slot != null)
              .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        title: Text(
          s.title,
          style: const TextStyle(
            fontFamily: fText,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (s.slot != null)
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Center(
                child: Text(
                  '${app.num((pct * 100).round())}٪',
                  style: TextStyle(color: c.gold, fontWeight: FontWeight.w600),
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
                  color: c.gold,
                  backgroundColor: c.surface2,
                ),
              )
            : null,
      ),
      body: ListenableBuilder(
        listenable: Speech.instance,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ArchHeader(
                over: s.slot != null
                    ? 'وِرد ${app.book.slotName(s.slot!)} · ${slotHint[s.slot]}'
                    : 'من الكتاب',
                title: s.title,
                under: s.author,
              ),
              if (s.counters.isNotEmpty && s.slot != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'اضغط على الذكر المعدود لتعدّه، وينتقل بك التطبيق إلى ما بعده عند تمامه.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.muted, fontSize: 12),
                  ),
                ),
              if (s.items.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        'هذا القسم في الكتاب صورة وليس نصًّا، وسيُضاف لاحقًا.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.muted),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              for (var ii = 0; ii < s.items.length; ii++)
                _item(context, app, s, ii, fs),
              if (s.slot != null) ...[
                const SizedBox(height: 22),
                Center(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: done ? c.surface2 : c.gold,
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
                            content: Text('تقبّل الله منك · ${s.title}'),
                          ),
                        );
                    },
                    icon: const Icon(Icons.check),
                    label: Text(
                      done ? 'تمّ هذا الورد اليوم' : 'أتممتُ هذا الورد',
                    ),
                  ),
                ),
                if (next != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Center(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => ReaderScreen(section: next),
                          ),
                        ),
                        child: Text(
                          'التالي: ${next.title}',
                          style: const TextStyle(
                            fontFamily: fText,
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
    );
  }

  Widget _item(
    BuildContext context,
    AppState app,
    Section s,
    int ii,
    double fs,
  ) {
    final c = context.c;
    final it = s.items[ii];
    switch (it.type) {
      case ItemType.subheading:
        return Padding(
          padding: const EdgeInsets.fromLTRB(0, 22, 0, 6),
          child: Row(
            children: [
              Expanded(child: Container(height: 1, color: c.line)),
              Flexible(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    it.heading ?? '',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: fText,
                      fontSize: fs * .95,
                      fontWeight: FontWeight.w700,
                      color: c.gold,
                      height: 1.7,
                    ),
                  ),
                ),
              ),
              Expanded(child: Container(height: 1, color: c.line)),
            ],
          ),
        );
      case ItemType.poem:
        return _Block(
          listen: _ListenButton(id: '${s.id}/$ii', text: it.speakText),
          children: [
            for (var vi = 0; vi < it.verses.length; vi++)
              _verse(context, app, s, ii, vi, fs),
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
            for (var pi = 0; pi < it.parts.length; pi++)
              _part(context, app, s, ii, pi, fs, instr),
          ],
        );
    }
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
          p.text,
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
      color: instr ? c.muted : (p.quran ? c.quran : c.ink),
    );
    if (!p.counted || s.slot == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p.text, style: base, textAlign: TextAlign.justify),
          if (p.raw != null)
            Text(
              p.raw!,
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
    final hi = base.copyWith(color: c.rep, fontWeight: FontWeight.w700);
    final InlineSpan span;
    if (p.repeatSpan != null && !done) {
      final a = p.repeatSpan![0], b = p.repeatSpan![1];
      span = TextSpan(
        style: base,
        children: [
          TextSpan(text: p.text.substring(0, a)),
          TextSpan(text: p.text.substring(a, b), style: hi),
          TextSpan(text: p.text.substring(b)),
        ],
      );
    } else {
      span = TextSpan(
        text: p.text,
        style: done ? base : (p.repeatSpan == null ? hi : base),
      );
    }
    return CounterBlock(
      key: keyFor(key),
      section: s,
      counterKey: key,
      target: p.count,
      raw: p.raw,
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
      color: counted && !done ? c.rep : c.ink,
      fontWeight: counted && !done ? FontWeight.w700 : FontWeight.w400,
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
              child: Text(v.halves[i], style: style),
            ),
        ],
      ),
    );
    if (!counted) return body;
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
        backgroundColor: on ? c.gold : c.goldSoft,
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
              duration: Duration(
                milliseconds: (800 + 3700 * remaining).round(),
              ),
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
      color: done ? Colors.transparent : c.repBg.withValues(alpha: .7),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _tap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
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
                      color: done ? c.done : c.gold,
                      child: done
                          ? Icon(Icons.check, color: c.done)
                          : Text(
                              app.num(v),
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                                color: c.green,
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
