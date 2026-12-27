import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../ui/line_icon.dart';
import '../ui/theme.dart';
import '../widgets/done_button.dart';
import 'awrad.dart';
import 'mawlid_scan.dart';
import 'more.dart';

/// مقطع من نص المولد. الأنواع:
/// b بسملة · h عنوان · c فصل · s عنوان فرعي · n تنبيه/إرشاد
/// p نثر · v بيت (صدر a وعجز b) · k لازمة قصيدة · r لازمة المولد (بيت) · rl لازمة (سطر).
class MawlidBlock {
  final String t;
  final String x, a, b;
  const MawlidBlock(this.t, {this.x = '', this.a = '', this.b = ''});
  factory MawlidBlock.fromJson(Map j) => MawlidBlock(
    j['t'] as String,
    x: (j['x'] ?? '') as String,
    a: (j['a'] ?? '') as String,
    b: (j['b'] ?? '') as String,
  );
}

class MawlidBook {
  final String id, title, short, author;
  final List<MawlidBlock> blocks;
  const MawlidBook({
    required this.id,
    required this.title,
    required this.short,
    required this.author,
    required this.blocks,
  });

  /// فهرس الفصول: (العنوان، رقم المقطع).
  List<(String, int)> get chapters => [
    for (var i = 0; i < blocks.length; i++)
      if (blocks[i].t == 'c' || blocks[i].t == 'h') (blocks[i].x, i),
  ];

  static List<MawlidBook> parse(String raw) => [
    for (final m in (jsonDecode(raw) as Map)['mawalid'] as List)
      MawlidBook(
        id: m['id'] as String,
        title: m['title'] as String,
        short: m['short'] as String,
        author: m['author'] as String,
        blocks: [
          for (final b in m['blocks'] as List) MawlidBlock.fromJson(b as Map),
        ],
      ),
  ];

  static Future<List<MawlidBook>>? _cache;
  static Future<List<MawlidBook>> load() =>
      _cache ??= rootBundle.loadString('assets/data/mawalid.json').then(parse);
}

/// يفتح مولدًا برمزه: السمان صور صفحاته، وغيره نص مكتوب.
Future<void> openMawlid(BuildContext context, String id) async {
  if (id == sammanScan.id) {
    push(context, const MawlidScanReader(sammanScan));
    return;
  }
  final b = (await MawlidBook.load()).where((b) => b.id == id).firstOrNull;
  if (b != null && context.mounted) push(context, MawlidReader(book: b));
}

/// تبويب «الموالد النبوية».
class MawalidScreen extends StatelessWidget {
  const MawalidScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const GreenHeader(
            title: 'الموالد النبوية',
            subtitle: 'في مولد الحبيب المصطفى ﷺ',
          ),
          Expanded(
            child: FutureBuilder(
              future: MawlidBook.load(),
              builder: (context, snap) {
                final books = snap.data;
                if (books == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    for (final b in books)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: IconRow(
                          icon: Ic.book,
                          title: b.short,
                          subtitle: b.author,
                          onTap: () => push(context, MawlidReader(book: b)),
                        ),
                      ),
                    for (final s in mawlidScans)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: IconRow(
                          icon: Ic.book,
                          title: s.title,
                          subtitle: s.subtitle,
                          onTap: () => push(context, MawlidScanReader(s)),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class MawlidReader extends StatefulWidget {
  final MawlidBook book;
  const MawlidReader({super.key, required this.book});
  @override
  State<MawlidReader> createState() => _MawlidReaderState();
}

class _MawlidReaderState extends State<MawlidReader> {
  late final _due = mawlidDue(widget.book.id);
  late final _keys = {
    for (final ch in widget.book.chapters) ch.$2: GlobalKey(),
  };

  void _index() {
    final c = context.c;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          for (final ch in widget.book.chapters)
            ListTile(
              leading: StarMark(size: 12, color: c.accent),
              title: Text(ch.$1, style: const TextStyle(fontFamily: fText)),
              onTap: () {
                Navigator.pop(ctx);
                final k = _keys[ch.$2]?.currentContext;
                if (k != null) {
                  Scrollable.ensureVisible(
                    k,
                    duration: const Duration(milliseconds: 400),
                  );
                }
              },
            ),
        ],
      ),
    );
  }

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
    final book = widget.book;

    // ۞ بالذهبي، وما بين ﴿ ﴾ بلون القرآن.
    InlineSpan rich(String s) {
      final spans = <InlineSpan>[];
      final re = RegExp(r'﴿[^﴾]*﴾|۞');
      var i = 0;
      for (final m in re.allMatches(s)) {
        if (m.start > i) spans.add(TextSpan(text: s.substring(i, m.start)));
        final t = m.group(0)!;
        spans.add(
          TextSpan(
            text: t,
            style: t == '۞'
                ? TextStyle(color: c.accent, fontSize: fs * .8)
                : TextStyle(color: c.quran),
          ),
        );
        i = m.end;
      }
      if (i < s.length) spans.add(TextSpan(text: s.substring(i)));
      return TextSpan(style: style, children: spans);
    }

    Widget verse(String a, String b, {TextStyle? st, Color? bg}) {
      final s = st ?? style;
      final w = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(a, textAlign: TextAlign.start, style: s),
          Text(b, textAlign: TextAlign.end, style: s),
        ],
      );
      if (bg == null) {
        return Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 10),
          child: w,
        );
      }
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: w,
      );
    }

    final rep = style.copyWith(fontWeight: FontWeight.w700, color: c.rep);

    Widget block(MawlidBlock b) {
      switch (b.t) {
        case 'b':
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              b.x,
              textAlign: TextAlign.center,
              style: style.copyWith(
                fontSize: fs + 3,
                color: c.greenText,
                fontWeight: FontWeight.w700,
              ),
            ),
          );
        case 'h' || 'c':
          return Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 10),
            child: ReadingSubheading(b.x, fontSize: b.t == 'h' ? fs : fs - 2),
          );
        case 's':
          return Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Text(
              b.x,
              textAlign: TextAlign.center,
              style: style.copyWith(
                fontWeight: FontWeight.w700,
                color: c.greenText,
              ),
            ),
          );
        case 'n':
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              b.x,
              textAlign: TextAlign.center,
              style: style.copyWith(
                fontFamily: fUi,
                fontSize: fs - 3,
                color: c.muted,
                height: 1.9,
              ),
            ),
          );
        case 'v':
          return verse(b.a, b.b);
        case 'k':
          return verse(b.a, b.b, st: rep, bg: c.greenSoft);
        case 'r':
          return verse(b.a, b.b, st: rep, bg: c.repBg);
        case 'rl':
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(b.x, textAlign: TextAlign.center, style: rep),
          );
        default:
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text.rich(rich(b.x), textAlign: TextAlign.justify),
          );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(book.short),
        actions: [
          if (book.chapters.length > 1)
            IconButton(
              tooltip: 'الفهرس',
              icon: const Icon(Icons.format_list_bulleted),
              onPressed: _index,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              book.title,
              textAlign: TextAlign.center,
              style: style.copyWith(
                fontSize: fs + 5,
                fontWeight: FontWeight.w700,
                color: c.gold,
              ),
            ),
            Text(
              book.author,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted, fontSize: 13),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < book.blocks.length; i++)
              KeyedSubtree(key: _keys[i], child: block(book.blocks[i])),
            if (_due case final due?)
              Padding(
                // يسع رسالة الإتمام فلا تغطي الزر.
                padding: const EdgeInsets.only(top: 24, bottom: 56),
                child: Center(child: MawlidDone(due)),
              ),
          ],
        ),
      ),
    );
  }
}
