import 'package:material_ui/material_ui.dart';

import '../data/content.dart';
import '../state/app_state.dart';
import '../ui/line_icon.dart';
import '../ui/theme.dart';
import 'awrad.dart';
import 'more.dart';

/// الوصايا مجموعةً بأسماء المشايخ؛ المرفقة مع التطبيق ثم ما يُنشر بعدها.
class WasayaScreen extends StatefulWidget {
  const WasayaScreen({super.key});
  @override
  State<WasayaScreen> createState() => _WasayaScreenState();
}

class _WasayaScreenState extends State<WasayaScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.read(context).refreshContent();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final bySheikh = <String, List<Wasiyya>>{};
    for (final w in app.wasaya) {
      bySheikh.putIfAbsent(w.sheikh, () => []).add(w);
    }
    return Scaffold(
      body: Column(
        children: [
          const GreenHeader(title: 'وصايا', subtitle: 'من مشايخ الطريقة'),
          Expanded(
            child: RefreshIndicator(
              onRefresh: app.refreshContent,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  for (final g in bySheikh.entries) ...[
                    SecTitle(g.key),
                    for (final w in g.value)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: IconRow(
                          icon: Ic.dua,
                          title: w.title,
                          subtitle: w.source.isEmpty ? null : w.source,
                          onTap: () => push(context, WasiyyaScreen(item: w)),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WasiyyaScreen extends StatelessWidget {
  final Wasiyya item;
  const WasiyyaScreen({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final fs = fontSteps[app.prefs.fontStep.clamp(0, 4)];
    final style = TextStyle(
      fontFamily: fText,
      fontSize: fs,
      height: 2.0,
      color: c.reading,
    );

    // السطر الذي فيه *** بيت شعر: صدره ثم عجزه.
    // والسطر المحاط بشرطتين طويلتين عنوان فرعي.
    Widget line(String l) {
      if (l.startsWith('—') && l.endsWith('—')) {
        return Text(
          l.replaceAll('—', '').trim(),
          textAlign: TextAlign.center,
          style: style.copyWith(fontWeight: FontWeight.w700, color: c.gold),
        );
      }
      // الحاشية: سطر يبدأ برقمها بين قوسين، بخط أصغر تحت خط فاصل.
      if (RegExp(r'^\([0-9٠-٩]+\)').hasMatch(l)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Divider(color: c.muted.withValues(alpha: .4), endIndent: 160),
            Text(
              app.num(l),
              textAlign: TextAlign.justify,
              style: style.copyWith(fontSize: fs * .8, color: c.muted),
            ),
          ],
        );
      }
      final halves = l.split('***');
      if (halves.length != 2) {
        return Text(app.num(l), textAlign: TextAlign.justify, style: style);
      }
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(halves[0].trim(), textAlign: TextAlign.start, style: style),
            Text(halves[1].trim(), textAlign: TextAlign.end, style: style),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(item.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
        children: [
          for (final para in item.body.split(RegExp(r'\n\s*\n')))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final l in para.split('\n'))
                    if (l.trim().isNotEmpty) line(l.trim()),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text(
            item.sheikh,
            textAlign: TextAlign.end,
            style: TextStyle(color: c.gold, fontWeight: FontWeight.w700),
          ),
          if (item.source.isNotEmpty)
            Text(
              item.source,
              textAlign: TextAlign.end,
              style: TextStyle(color: c.muted, fontSize: 12),
            ),
        ],
      ),
    );
  }
}
