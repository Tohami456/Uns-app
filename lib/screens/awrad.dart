import 'package:material_ui/material_ui.dart';

import '../data/categories.dart';
import '../data/content.dart';
import '../data/models.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../state/stats.dart';
import '../ui/line_icon.dart';
import '../ui/theme.dart';
import 'diwan.dart';
import 'mawlid.dart';
import 'media.dart';
import 'more.dart';
import 'reader.dart';
import 'sanad.dart';
import 'videos.dart';
import 'wasaya.dart';

const _filters = {
  'all': 'الكل',
  'daily': 'اليومية',
  'fav': 'المفضلة',
  'saved': 'المحفوظة',
};

class AwradScreen extends StatefulWidget {
  const AwradScreen({super.key});
  @override
  State<AwradScreen> createState() => _AwradScreenState();
}

class _AwradScreenState extends State<AwradScreen> {
  String filter = 'all';
  String query = '';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return Column(
      children: [
        const GreenHeader(title: 'الأوراد', subtitle: 'اختر وردك وابدأ'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              TextField(
                onChanged: (v) => setState(() => query = v.trim()),
                decoration: InputDecoration(
                  hintText: 'ابحث عن ورد أو دعاء',
                  prefixIcon: Icon(Icons.search, color: c.muted),
                  isDense: true,
                  filled: true,
                  fillColor: c.surface,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide(color: c.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide(color: c.greenText),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  for (final f in _filters.entries)
                    PickChip(
                      label: f.value,
                      selected: filter == f.key,
                      onTap: () => setState(() => filter = f.key),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              ..._body(context, app),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _body(BuildContext context, AppState app) {
    Widget tile(Section s) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SectionTile(section: s),
    );
    if (query.isNotEmpty) {
      final q = normalizeAr(query);
      final found = app.book.sections
          .where(
            (s) =>
                !hiddenSections.contains(s.id) &&
                normalizeAr('${s.title} ${s.author ?? ''}').contains(q),
          )
          .toList();
      if (found.isEmpty) return [const EmptyNote('لا نتائج لهذا البحث.')];
      return [for (final s in found) tile(s)];
    }
    switch (filter) {
      case 'daily':
        return [
          for (final k in slotOrder)
            if (app.book.bySlot(k).isNotEmpty) ...[
              SecTitle('${app.book.slotName(k)} · ${slotHint[k]}'),
              for (final s in app.book.bySlot(k)) tile(s),
            ],
        ];
      case 'fav' || 'saved':
        final ids = filter == 'fav' ? app.favorites : app.saved;
        final list = app.book.sections
            .where((s) => ids.contains(s.id) && !hiddenSections.contains(s.id))
            .toList();
        if (list.isEmpty) {
          return [
            EmptyNote(
              filter == 'fav'
                  ? 'لا مفضلة بعد. اضغط على القلب أعلى صفحة القراءة.'
                  : 'لا محفوظات بعد. اضغط على علامة الحفظ أعلى صفحة القراءة.',
            ),
          ];
        }
        return [for (final s in list) tile(s)];
      default:
        return [
          for (final cat in wirdCategories)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: IconRow(
                icon: cat.icon,
                title: cat.title,
                subtitle: cat.subtitle,
                onTap: () => push(context, CategoryScreen(category: cat)),
              ),
            ),
        ];
    }
  }
}

class PickChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const PickChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: c.green,
      backgroundColor: c.surface,
      labelStyle: TextStyle(
        fontFamily: fUi,
        fontSize: 13,
        color: selected ? Colors.white : c.ink,
      ),
      side: BorderSide(color: selected ? c.green : c.line),
      shape: const StadiumBorder(),
      onSelected: (_) => onTap(),
    );
  }
}

class EmptyNote extends StatelessWidget {
  final String text;
  const EmptyNote(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(color: context.c.muted, height: 1.9),
    ),
  );
}

/// صف بأيقونة خطية في مربع، وعنوان ووصف.
class IconRow extends StatelessWidget {
  final String icon, title;
  final String? subtitle, mark;
  final VoidCallback onTap;

  /// يحلّ محل الأيقونة إن وُجد.
  final Widget? leading;
  const IconRow({
    super.key,
    required this.icon,
    this.leading,
    required this.title,
    this.subtitle,
    this.mark,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              leading ??
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: c.greenSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: LineIcon(icon, size: 30, color: c.greenText),
                  ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: fTitle,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: TextStyle(color: c.muted, fontSize: 12),
                      ),
                  ],
                ),
              ),
              if (mark != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    mark!,
                    style: TextStyle(
                      color: c.greenText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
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

class CategoryScreen extends StatelessWidget {
  final WirdCategory category;
  const CategoryScreen({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final today = app.dayKey();
    final ready = category.entries.where((e) => !e.pending).toList();
    final done = ready.where((e) => entryPct(app, e, today) >= 1).length;

    String? mark(WirdEntry e) {
      if (e.pending) return null;
      final p = entryPct(app, e, today);
      if (p >= 1) return 'مكتمل';
      return p > 0 ? '${app.num((p * 100).round())}٪' : null;
    }

    return Scaffold(
      body: Column(
        children: [
          GreenHeader(
            title: category.title,
            subtitle: 'أنجزت ${app.num(done)} من ${app.num(ready.length)}',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                for (final e in category.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: IconRow(
                      icon: e.icon,
                      title: e.label,
                      subtitle: e.pending
                          ? 'نصه لم يُضف بعد'
                          : (e.ids.length > 1
                                ? '${app.num(e.ids.length)} صيغ'
                                : fullName(
                                    e.sections(app.book).firstOrNull?.author,
                                  )),
                      mark: mark(e),
                      onTap: () => _open(context, app, e),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, AppState app, WirdEntry e) {
    final secs = e.sections(app.book);
    if (secs.isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('سيُضاف نص «${e.label}» من المصدر المعتمد.')),
        );
    } else if (secs.length == 1) {
      openReader(context, secs.first);
    } else {
      push(context, SectionListScreen(title: e.label, sections: secs));
    }
  }
}

class SectionListScreen extends StatelessWidget {
  final String title;
  final List<Section> sections;
  const SectionListScreen({
    super.key,
    required this.title,
    required this.sections,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        GreenHeader(title: title),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              for (final s in sections)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SectionTile(section: s),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// المكتبة: الكتب (الدواوين والمولد والوصايا والسند)، ثم الصوتيات والمرئيات.
/// الدروس والسماع لا تظهر حتى يُنشر فيها شيء.
/// مربعات «الكتب» في المكتبة، وهي نفسها تظهر في آخر الرئيسية.
List<Widget> bookTiles(BuildContext context, {bool withSanad = true}) => [
  LibraryTile(
    icon: Ic.book,
    title: 'دواوين شعرية',
    subtitle: 'مديح وقصائد',
    onTap: () => push(context, const BarePage('دواوين شعرية', DiwansScreen())),
  ),
  LibraryTile(
    icon: Ic.book,
    title: 'الموالد النبوية',
    subtitle: 'في مولد الحبيب ﷺ',
    onTap: () => push(context, const MawalidScreen()),
  ),
  LibraryTile(
    icon: Ic.dua,
    title: 'وصايا',
    subtitle: 'نصح وإرشاد القوم',
    onTap: () => push(context, const WasayaScreen()),
  ),
  if (withSanad) sanadTile(context),
];

LibraryTile sanadTile(BuildContext context) => LibraryTile(
  icon: Ic.tree,
  title: 'سند الطريقة',
  subtitle: 'السمانية الإمامية القريبية',
  onTap: () => push(context, const SanadScreen()),
);

/// مربعات «صوتيات ومرئيات»؛ ما ليس فيه شيء منشور يفتح شاشة «قريبًا».
List<Widget> mediaTiles(BuildContext context, AppState app) => [
  LibraryTile(
    icon: Ic.mic,
    title: 'الدروس',
    subtitle: 'محاضرات وقنوات',
    onTap: () => push(
      context,
      hasLessons(app.content)
          ? const LessonsScreen()
          : const ComingSoonScreen('الدروس'),
    ),
  ),
  LibraryTile(
    icon: Ic.wave,
    title: 'السماع',
    subtitle: 'إنشاد ومدائح',
    onTap: () => push(
      context,
      app.content.sama.isNotEmpty
          ? const SamaScreen()
          : const ComingSoonScreen('السماع'),
    ),
  ),
  LibraryTile(
    icon: Ic.video,
    title: 'فيديوهات',
    subtitle: 'قناة يوتيوب',
    onTap: () => push(context, const VideosScreen()),
  ),
];

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      body: Column(
        children: [
          const GreenHeader(
            title: 'المكتبة',
            subtitle: 'الكتب والدواوين والصوتيات والمرئيات',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                const SecTitle('الكتب'),
                TileGrid(children: bookTiles(context)),
                const SecTitle('صوتيات ومرئيات'),
                TileGrid(children: mediaTiles(context, app)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// شبكة من ثلاثة أعمدة يأخذ كل صف فيها ارتفاع أطول مربعاته.
class TileGrid extends StatelessWidget {
  final List<Widget> children;
  const TileGrid({super.key, required this.children});
  @override
  Widget build(BuildContext context) {
    const n = 3;
    return Column(
      children: [
        for (var r = 0; r < children.length; r += n)
          Padding(
            padding: EdgeInsets.only(top: r == 0 ? 0 : 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = r; i < r + n; i++) ...[
                    if (i > r) const SizedBox(width: 10),
                    Expanded(
                      child: i < children.length
                          ? children[i]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// مربع في شبكة المكتبة: أيقونة وعنوان عريض وتحته وصف صغير.
class LibraryTile extends StatelessWidget {
  final String icon, title, subtitle;
  final VoidCallback onTap;
  const LibraryTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 12, 6, 8),
          child: Column(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: headerGradient(c),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: LineIcon(icon, color: c.lite),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: fTitle,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, height: 1.3, color: c.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionTile extends StatelessWidget {
  final Section section;
  const SectionTile({super.key, required this.section});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final s = section;
    final pct = s.kind == 'wird' ? app.pct(s) : null;
    final done = s.kind == 'wird' && app.isDone(s);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openReader(context, s),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              if (pct != null)
                Ring(
                  value: pct,
                  size: 46,
                  color: done ? c.done : null,
                  child: done
                      ? Icon(Icons.check, size: 20, color: c.done)
                      : Text(
                          '${app.num((pct * 100).round())}٪',
                          style: const TextStyle(fontSize: 11),
                        ),
                )
              else
                const StarMark(size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.num(s.title),
                      style: const TextStyle(
                        fontFamily: fTitle,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (s.author != null)
                      Text(
                        s.author!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
    );
  }
}

/// تُفتح من أيقونة لم يُنشر محتواها بعد.
class ComingSoonScreen extends StatelessWidget {
  final String title;
  const ComingSoonScreen(this.title, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          'قريبًا بإذن الله',
          style: TextStyle(
            fontFamily: fTitle,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: c.greenText,
          ),
        ),
      ),
    );
  }
}
