import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/nusus.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

NassMoment nassMomentOf(AppState app, DateTime now) {
  final t = app.times.prayersFor(now);
  final adj = app.prefs.hijriAdjust;
  return NassMoment(
    slot: app.times.currentSlot(now),
    today: hijriOf(now, adj),
    tomorrow: hijriOf(now.add(const Duration(days: 1)), adj),
    afterMaghrib: !now.isBefore(t['maghrib']!),
    beforeFajr: now.isBefore(t['fajr']!),
    weekday: now.weekday,
  );
}

/// بطاقة الصفحة الرئيسية: نص يتجدد حسب الوقت والمناسبة، ولمسها يعرض نصًا آخر.
class NususCard extends StatefulWidget {
  final DateTime now;
  const NususCard({super.key, required this.now});
  @override
  State<NususCard> createState() => _NususCardState();
}

class _NususCardState extends State<NususCard> {
  // يبدأ من موضع مختلف في كل فتح للتطبيق.
  int _n = Random().nextInt(1 << 16);
  final Future<NususLibrary> _library = rootBundle
      .loadString('assets/data/nusus.json', cache: false)
      .then(NususLibrary.parse);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return FutureBuilder<NususLibrary>(
      future: _library,
      builder: (context, snap) {
        final lib = snap.data;
        final p = lib?.pick(nassMomentOf(app, widget.now), _n);
        if (p == null) return const SizedBox.shrink();
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => setState(() => _n++),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _NassView(
                  key: ValueKey(p.nass.id),
                  pick: p,
                  c: c,
                  num: app.num,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NassView extends StatelessWidget {
  final NassPick pick;
  final OnsColors c;
  final String Function(Object) num;
  const _NassView({
    super.key,
    required this.pick,
    required this.c,
    required this.num,
  });

  @override
  Widget build(BuildContext context) {
    final n = pick.nass;
    final style = TextStyle(
      fontFamily: fText,
      fontSize: 20,
      height: 1.9,
      color: c.reading,
    );
    final Widget body;
    if (n.isShiir) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final v in n.verses)
            if (v.$2.isEmpty)
              // شطر منفرد (خامس التخميس) يُكتب في الوسط.
              Text(v.$1, textAlign: TextAlign.center, style: style)
            else
              for (final (i, half) in [v.$1, v.$2].indexed)
                Text(
                  half,
                  textAlign: i == 0 ? TextAlign.start : TextAlign.end,
                  style: style,
                ),
        ],
      );
    } else if (n.isQuran) {
      final mark = style.copyWith(color: c.gold);
      body = Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '﴿ ', style: mark),
            TextSpan(
              text: n.text,
              style: style.copyWith(
                fontFamily: fMushaf,
                fontSize: 21,
                height: 2.1,
              ),
            ),
            TextSpan(text: ' ﴾', style: mark),
          ],
        ),
        textAlign: TextAlign.center,
      );
    } else {
      body = Text(n.text, textAlign: TextAlign.center, style: style);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                pick.group.shortTitle,
                style: TextStyle(color: c.gold, fontSize: 13, height: 1.6),
              ),
            ),
            Icon(Icons.autorenew_rounded, size: 16, color: c.muted),
          ],
        ),
        const SizedBox(height: 4),
        body,
        const SizedBox(height: 4),
        Text(
          num(n.source),
          textAlign: TextAlign.end,
          style: TextStyle(color: c.muted, fontSize: 12, height: 1.6),
        ),
      ],
    );
  }
}
