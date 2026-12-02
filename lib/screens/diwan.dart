import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

// ديوان "رشفات المدام" من assets/data/diwan.json

/// بيت: صدر وعجز، أو أجزاء الموشّح (ثلاثة = سطر دور، واحد = قفل في الوسط).
class DVerse {
  final int n;
  final List<String> segs;
  final bool strophic;
  final String norm;
  DVerse(this.n, this.segs, {this.strophic = false})
    : norm = normalizeAr(segs.join(' '));

  factory DVerse.fromJson(Map v) {
    final n = (v['n'] as num).toInt();
    final parts = v['parts'] as List?;
    if (parts != null) {
      return DVerse(n, [for (final x in parts) '$x'], strophic: true);
    }
    return DVerse(n, [v['sadr'] as String? ?? '', v['ajz'] as String? ?? '']);
  }

  String get spoken => segs.join(strophic ? ' ' : '، ');
  String get snippet => segs.join(' ... ');
}

class Poem {
  final String id;
  final int number;
  final String author, intro, letter, title;
  final int? page;
  final List<DVerse> verses;
  final String normTitle;
  Poem({
    required this.id,
    required this.number,
    required this.author,
    required this.intro,
    required this.letter,
    required this.title,
    required this.page,
    required this.verses,
  }) : normTitle = normalizeAr(title);
}

/// نفس تطبيع بيانات الديوان: حذف التشكيل، أإآ←ا، ى←ي، ة←ه، ؤ←و، ئ←ي.
String normalizeAr(String s) {
  s = s.replaceAll(RegExp('[ً-ٰٟۖ-ۭـ]'), '');
  const map = {
    'أ': 'ا',
    'إ': 'ا',
    'آ': 'ا',
    'ٱ': 'ا',
    'ى': 'ي',
    'ة': 'ه',
    'ؤ': 'و',
    'ئ': 'ي',
  };
  final b = StringBuffer();
  for (final ch in s.split('')) {
    b.write(map[ch] ?? ch);
  }
  return b
      .toString()
      .replaceAll(RegExp(r'[^ء-ي\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// عنوان القسم: "حرف الهمزة"، أما أقسام المنظومات فتُعرض باسمها.
String letterTitle(String l) =>
    l.startsWith('منظوم') || l.split(' ').length > 3 ? l : 'حرف $l';

class Diwan {
  final String title;
  final List<Poem> poems;
  Diwan(this.title, this.poems);

  static Diwan? _cache;
  static Future<Diwan> load() async {
    if (_cache != null) return _cache!;
    final j = jsonDecode(
      await rootBundle.loadString('assets/data/diwan.json'),
    ) as Map<String, dynamic>;
    final book = j['book'];
    final title = book is Map
        ? (book['title'] as String? ?? 'الديوان')
        : '$book';
    final poems = <Poem>[
      for (final p in (j['poems'] as List))
        Poem(
          id: p['id'] as String,
          number: (p['number'] as num?)?.toInt() ?? 0,
          author: fullName(p['author'] as String?) ?? '',
          intro: p['intro'] as String? ?? '',
          letter: p['letter'] as String? ?? '',
          title: p['title'] as String? ?? '',
          page: (p['page'] as num?)?.toInt(),
          verses: [
            for (final v in (p['verses'] as List)) DVerse.fromJson(v as Map),
          ],
        ),
    ];
    return _cache = Diwan(title, poems);
  }
}

/// تبويب «الدواوين الشعرية»: قائمة الدواوين، وأولها رشفات المدام.
class DiwansScreen extends StatelessWidget {
  const DiwansScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            'الدواوين الشعرية',
            style: TextStyle(fontFamily: fDisplay, fontSize: 30, color: c.ink),
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const DiwanScreen())),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 72,
                      decoration: BoxDecoration(
                        color: c.green,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: c.gold, width: 2),
                      ),
                      child: Icon(Icons.auto_stories, color: c.gold),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'رشفات المدام',
                            style: TextStyle(
                              fontFamily: fText,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'للشيخ قريب الله',
                            style: TextStyle(color: c.gold, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'قصائد مرتبة على حروف القافية، مع البحث بالقصيدة أو البيت',
                            style: TextStyle(color: c.muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_left, color: c.muted),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'ستُضاف دواوين أخرى لاحقًا بإذن الله.',
            textAlign: TextAlign.center,
            style: TextStyle(color: c.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class DiwanScreen extends StatefulWidget {
  const DiwanScreen({super.key});
  @override
  State<DiwanScreen> createState() => _DiwanScreenState();
}

class _DiwanScreenState extends State<DiwanScreen> {
  late final Future<Diwan> _f = Diwan.load();
  String q = '';

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final app = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('رشفات المدام'), backgroundColor: c.bg),
      body: FutureBuilder<Diwan>(
        future: _f,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Text(
                'تعذّر تحميل الديوان',
                style: TextStyle(color: c.muted),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = snap.data!;
          final nq = normalizeAr(q);
          final results = <(Poem, DVerse?)>[];
          if (nq.isNotEmpty) {
            for (final p in d.poems) {
              if (p.normTitle.contains(nq)) {
                results.add((p, null));
                continue;
              }
              final v = p.verses.where((v) => v.norm.contains(nq)).firstOrNull;
              if (v != null) results.add((p, v));
            }
          }
          final byLetter = <String, List<Poem>>{};
          for (final p in d.poems) {
            byLetter.putIfAbsent(p.letter, () => []).add(p);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              ArchHeader(
                over: 'ديوان',
                title: d.title,
                under: 'للشيخ قريب الله · ${app.num(d.poems.length)} قصيدة',
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'ابحث بأول القصيدة أو بأي بيت',
                  filled: true,
                  fillColor: c.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: c.line),
                  ),
                ),
                onChanged: (v) => setState(() => q = v),
              ),
              if (nq.isNotEmpty) ...[
                SecTitle('النتائج (${app.num(results.length)})'),
                if (results.isEmpty)
                  Text('لا نتائج', style: TextStyle(color: c.muted)),
                for (final r in results) _tile(context, app, r.$1, r.$2),
              ] else
                for (final e in byLetter.entries) ...[
                  SecTitle(letterTitle(e.key)),
                  for (final p in e.value) _tile(context, app, p, null),
                ],
            ],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, AppState app, Poem p, DVerse? hit) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: c.goldSoft,
            foregroundColor: c.green,
            child: Text(
              app.num(p.number),
              style: const TextStyle(fontSize: 13),
            ),
          ),
          title: Text(
            p.title,
            style: const TextStyle(
              fontFamily: fText,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${p.author} · ${app.num(p.verses.length)} بيتًا',
                style: TextStyle(color: c.muted, fontSize: 12),
              ),
              if (hit != null)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: c.repBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${app.num(hit.n)}: ${hit.snippet}',
                    style: TextStyle(
                      fontFamily: fText,
                      color: c.rep,
                      fontSize: 15,
                    ),
                  ),
                ),
            ],
          ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PoemScreen(poem: p, focus: hit?.n),
            ),
          ),
        ),
      ),
    );
  }
}

class PoemScreen extends StatefulWidget {
  final Poem poem;
  final int? focus;
  const PoemScreen({super.key, required this.poem, this.focus});
  @override
  State<PoemScreen> createState() => _PoemScreenState();
}

class _PoemScreenState extends State<PoemScreen> {
  final _focusKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.focus != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _focusKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            alignment: .3,
            duration: const Duration(milliseconds: 400),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final p = widget.poem;
    final fs = fontSteps[app.prefs.fontStep.clamp(0, 4)];
    return Scaffold(
      appBar: AppBar(
        title: Text('القصيدة ${app.num(p.number)}'),
        backgroundColor: c.bg,
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth > 620;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ArchHeader(
                  over: p.intro.trim().isEmpty ? null : p.intro,
                  title: p.title,
                  under:
                      '${p.author}${p.page != null ? ' · ص ${app.num(p.page!)}' : ''}',
                ),
                const SizedBox(height: 10),
                for (final v in p.verses)
                  Container(
                    key: v.n == widget.focus ? _focusKey : null,
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: v.n == widget.focus ? c.repBg : c.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.line.withValues(alpha: .7)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 26,
                          child: Text(
                            app.num(v.n),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.gold, fontSize: 12),
                          ),
                        ),
                        Expanded(child: _segs(v, wide, c, fs)),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _segs(DVerse v, bool wide, UnsColors c, double fs) {
    final st = _vs(c, fs);
    if (v.segs.length == 1) {
      return Text(v.segs.first, textAlign: TextAlign.center, style: st);
    }
    if (wide) {
      return Row(
        children: [
          for (var i = 0; i < v.segs.length; i++) ...[
            if (i > 0) const SizedBox(width: 16),
            Expanded(
              child: Text(v.segs[i], textAlign: TextAlign.center, style: st),
            ),
          ],
        ],
      );
    }
    final last = v.segs.length - 1;
    return Column(
      children: [
        for (var i = 0; i <= last; i++)
          Align(
            alignment: i == 0
                ? AlignmentDirectional.centerStart
                : (i == last
                      ? AlignmentDirectional.centerEnd
                      : Alignment.center),
            child: Text(v.segs[i], style: st),
          ),
      ],
    );
  }

  TextStyle _vs(UnsColors c, double fs) => TextStyle(
    fontFamily: fText,
    fontSize: fs * .95,
    height: 1.9,
    color: c.ink,
  );
}
