import 'package:material_ui/material_ui.dart';

import '../data/day_cycle.dart' show kahfNight;
import '../data/quran.dart';
import '../data/specials.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import '../widgets/done_button.dart';
import 'awrad.dart';
import 'diwan.dart';

const _credit = 'رواية حفص عن عاصم · نص المصحف وخطه من مجمع الملك فهد لطباعة المصحف الشريف';

/// فهرس السور مرتبةً؛ لا تُنزَّل السورة إلا عند فتحها.
class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});
  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  String query = '';
  Set<int> saved = {};
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_asked) {
      _asked = true;
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final s = await AppScope.read(context).quran.saved();
    if (mounted) setState(() => saved = s);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final q = normalizeAr(query);
    final list = q.isEmpty
        ? app.quranIndex.surahs
        : app.quranIndex.surahs
              .where(
                (s) => normalizeAr(s.name).contains(q) || app.num(s.n) == query,
              )
              .toList();
    return Column(
      children: [
        const GreenHeader(
          title: 'القرآن الكريم',
          subtitle: 'تُنزَّل السورة عند فتحها أول مرة',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: TextField(
            onChanged: (v) => setState(() => query = v.trim()),
            decoration: InputDecoration(
              hintText: 'ابحث باسم السورة',
              prefixIcon: Icon(Icons.search, color: c.muted),
              isDense: true,
              filled: true,
              fillColor: c.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const EmptyNote('لا سورة بهذا الاسم.')
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                  itemCount: list.length,
                  itemBuilder: (context, i) => _row(context, app, list[i]),
                ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, AppState app, Surah s) {
    final c = context.c;
    final here = saved.contains(s.n);
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SurahScreen(surah: s)),
            );
            if (mounted) await _refresh();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.greenSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    app.num(s.n),
                    style: TextStyle(
                      color: c.greenText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'سورة ${s.name}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${s.makki ? 'مكية' : 'مدنية'} · آياتها ${app.num(s.ayat)}',
                        style: TextStyle(color: c.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Icon(
                  here ? Icons.check_circle : Icons.download_outlined,
                  size: 20,
                  color: here ? c.done : c.muted,
                  semanticLabel: here ? 'منزَّلة' : 'غير منزَّلة',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// يفتح السورة [n] كاملة.
void openSurah(BuildContext context, int n) {
  final s = AppScope.read(
    context,
  ).quranIndex.surahs.where((s) => s.n == n).firstOrNull;
  if (s == null) return;
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => SurahScreen(surah: s)));
}

class SurahScreen extends StatefulWidget {
  final Surah surah;
  const SurahScreen({super.key, required this.surah});
  @override
  State<SurahScreen> createState() => _SurahScreenState();
}

class _SurahScreenState extends State<SurahScreen> {
  Future<List<String>>? _ayat;

  /// ورد الجمعة إن فُتحت الكهف في وقته، ولو امتدت قراءتها بعده.
  late final _due = widget.surah.n == kahfNight.surah
      ? kahfDue(AppScope.read(context), DateTime.now())
      : null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ayat ??= AppScope.read(context).quran.load(widget.surah);
  }

  /// فقرات متقاربة الطول، فلا تُبنى السور الطوال دفعة واحدة.
  static List<String> _chunks(List<String> ayat) {
    final out = <String>[];
    final b = StringBuffer();
    for (final a in ayat) {
      if (b.isNotEmpty) b.write(' ');
      b.write(a);
      if (b.length > 700) {
        out.add(b.toString());
        b.clear();
      }
    }
    if (b.isNotEmpty) out.add(b.toString());
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final s = widget.surah;
    final fs = fontSteps[app.prefs.fontStep.clamp(0, 4)] * 1.2;
    final text = TextStyle(
      fontFamily: fMushaf,
      fontSize: fs,
      height: 2.1,
      color: c.reading,
    );
    final next = s.n < app.quranIndex.surahs.length
        ? app.quranIndex.surahs[s.n]
        : null;
    return Scaffold(
      appBar: AppBar(title: Text('سورة ${s.name}')),
      body: FutureBuilder<List<String>>(
        future: _ayat,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'تعذّر تنزيل السورة. تأكد من اتصالك بالإنترنت ثم أعد المحاولة.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.muted, height: 2),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: c.green),
                      onPressed: () => setState(() {
                        _ayat = app.quran.load(s);
                      }),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            );
          }
          final ayat = snap.data;
          if (ayat == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final chunks = _chunks(ayat);
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            itemCount: chunks.length + 2,
            itemBuilder: (context, i) {
              if (i == 0) {
                // الفاتحة بسملتها آيتها الأولى، والتوبة بلا بسملة.
                return s.n == 1 || s.n == 9
                    ? const SizedBox.shrink()
                    : Text(
                        app.quranIndex.basmala,
                        textAlign: TextAlign.center,
                        style: text.copyWith(color: c.greenText),
                      );
              }
              if (i <= chunks.length) {
                return Text(
                  chunks[i - 1],
                  textAlign: TextAlign.justify,
                  textDirection: TextDirection.rtl,
                  style: text,
                );
              }
              return Column(
                children: [
                  const SizedBox(height: 18),
                  if (_due case final due?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: MawlidDone(due),
                    ),
                  Text(
                    _credit,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.muted, fontSize: 11),
                  ),
                  if (next != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => SurahScreen(surah: next),
                          ),
                        ),
                        child: Text('التالية: سورة ${next.name}'),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
