import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/content.dart';
import '../services/audio_files.dart';
import '../services/player.dart';
import '../state/app_state.dart';
import '../ui/line_icon.dart';
import '../ui/theme.dart';
import 'awrad.dart';
import 'more.dart';
import 'player.dart';

Future<void> openExternal(BuildContext context, String url) async {
  final m = ScaffoldMessenger.of(context);
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok) {
    m.showSnackBar(const SnackBar(content: Text('تعذّر فتح الرابط')));
  }
}

void openMedia(BuildContext context, MediaItem item) {
  if (item.playable) {
    AudioHub.instance.play(item);
    push(context, const PlayerScreen());
  } else {
    openExternal(context, item.url);
  }
}

/// هيكل صفحات «من رحاب المسيد»: رأس، وقائمة تُسحب للتحديث، ومشغّل مصغّر.
class _RealmPage extends StatefulWidget {
  final String title, subtitle;
  final List<Widget> Function(BuildContext, AppState) children;
  const _RealmPage({
    required this.title,
    required this.subtitle,
    required this.children,
  });
  @override
  State<_RealmPage> createState() => _RealmPageState();
}

class _RealmPageState extends State<_RealmPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioFiles.instance.load();
      if (mounted) AppScope.read(context).refreshContent();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      body: Column(
        children: [
          GreenHeader(title: widget.title, subtitle: widget.subtitle),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                final m = ScaffoldMessenger.of(context);
                if (!await app.refreshContent()) {
                  m.showSnackBar(
                    const SnackBar(content: Text('تعذّر التحديث الآن')),
                  );
                }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
                children: widget.children(context, app),
              ),
            ),
          ),
          const MiniPlayer(),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  final List<String> labels;
  final int value;
  final ValueChanged<int> onChanged;
  const _Tabs(this.labels, this.value, this.onChanged);
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    children: [
      for (var i = 0; i < labels.length; i++)
        PickChip(
          label: labels[i],
          selected: value == i,
          onTap: () => onChanged(i),
        ),
    ],
  );
}

/// سطر حال الملف: حجمه، أو تقدّم تنزيله.
class _FileState extends StatelessWidget {
  final MediaItem item;
  const _FileState(this.item);
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final files = AudioFiles.instance;
    return ListenableBuilder(
      listenable: files,
      builder: (context, _) {
        final p = files.progressOf(item);
        final size = item.sizeMb > 0
            ? '${app.num(item.sizeMb)} ميغابايت'
            : '';
        if (p != null) {
          return Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(value: p == 0 ? null : p),
                const SizedBox(height: 3),
                Text(
                  'جارٍ التنزيل ${app.num((p * 100).round())}٪',
                  style: TextStyle(color: c.muted, fontSize: 12),
                ),
              ],
            ),
          );
        }
        return size.isEmpty
            ? const SizedBox.shrink()
            : Text(size, style: TextStyle(color: c.muted, fontSize: 12));
      },
    );
  }
}

/// تنزيل اختياري للمقطع، ثم حذفه لمن شاء. وعلى الويب يفتح الملف ليحفظه المتصفح.
class _DownloadButton extends StatelessWidget {
  final MediaItem item;
  const _DownloadButton(this.item);

  Future<void> _download(BuildContext context) async {
    final m = ScaffoldMessenger.of(context);
    if (!await AudioFiles.instance.download(item)) {
      m.showSnackBar(
        const SnackBar(
          content: Text('تعذّر التنزيل. تأكد من الاتصال ثم أعد المحاولة.'),
        ),
      );
    }
  }

  Future<void> _delete(BuildContext context) async {
    final app = AppScope.read(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الملف من الجهاز؟'),
        content: Text(
          'يبقى «${app.num(item.title)}» في القائمة، ويمكنك سماعه بالإنترنت '
          'أو تنزيله مرة أخرى.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (yes == true) await AudioFiles.instance.delete(item);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final files = AudioFiles.instance;
    return ListenableBuilder(
      listenable: files,
      builder: (context, _) {
        if (files.progressOf(item) != null) return const SizedBox.shrink();
        if (files.isSaved(item)) {
          return IconButton(
            tooltip: 'حذف من الجهاز',
            onPressed: () => _delete(context),
            icon: Icon(Icons.delete_outline, color: c.muted),
          );
        }
        return IconButton(
          tooltip: 'تنزيل',
          onPressed: () => files.canSave
              ? _download(context)
              : openExternal(context, '${item.streamUri()}'),
          icon: Icon(Icons.download_outlined, color: c.muted),
        );
      },
    );
  }
}

class _MediaCard extends StatelessWidget {
  final MediaItem item;
  final bool favorite;
  const _MediaCard(this.item, {this.favorite = false});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final sub = [
      item.speaker,
      item.series,
      item.date,
    ].where((x) => x.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 10),
          leading: CircleAvatar(
            backgroundColor: c.green,
            foregroundColor: Colors.white,
            child: Icon(
              item.playable
                  ? Icons.play_arrow_rounded
                  : (item.type == 'video'
                        ? Icons.ondemand_video
                        : Icons.open_in_new),
              textDirection: TextDirection.ltr,
            ),
          ),
          title: Text(
            app.num(item.title),
            style: const TextStyle(
              fontFamily: fTitle,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sub.isNotEmpty)
                Text(
                  app.num(sub),
                  style: TextStyle(color: c.muted, fontSize: 12),
                ),
              if (item.poet.isNotEmpty)
                Text(
                  '${item.kind == 'madih' ? 'كلمات' : 'شعر'}: ${item.poet}',
                  style: TextStyle(color: c.muted, fontSize: 12),
                ),
              if (item.playable) _FileState(item),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (item.playable) _DownloadButton(item),
              if (favorite)
                IconButton(
                  tooltip: 'المفضلة',
                  onPressed: () => app.toggleMediaFavorite(item.id),
                  icon: Icon(
                    app.mediaFavorites.contains(item.id)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: c.greenText,
                  ),
                ),
            ],
          ),
          onTap: () => openMedia(context, item),
        ),
      ),
    );
  }
}

/// يفتح القناة في تطبيق تليجرام، وإلا في المتصفح.
Future<void> openChannel(BuildContext context, Channel ch) async {
  final name = ch.telegramName;
  if (name != null) {
    try {
      if (await launchUrl(
        Uri.parse('tg://resolve?domain=$name'),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {}
  }
  if (context.mounted) await openExternal(context, ch.url);
}

class _ChannelCard extends StatelessWidget {
  final Channel ch;
  const _ChannelCard(this.ch);
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 10),
          leading: CircleAvatar(
            backgroundColor: c.green,
            foregroundColor: Colors.white,
            child: const Icon(Icons.menu_book_rounded, size: 20),
          ),
          title: Text(
            app.num(ch.title),
            style: const TextStyle(
              fontFamily: fTitle,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: ch.speaker.isEmpty
              ? null
              : Text(
                  app.num(ch.speaker),
                  style: TextStyle(color: c.muted, fontSize: 12.5),
                ),
          trailing: Icon(Icons.chevron_right, color: c.muted),
          onTap: () => push(context, ChannelScreen(ch: ch)),
        ),
      ),
    );
  }
}

/// نافذة خاصة بسلسلة دروس: تعريفها وزر قناتها، ثم ما نُشر منها في التطبيق.
class ChannelScreen extends StatelessWidget {
  final Channel ch;
  const ChannelScreen({super.key, required this.ch});
  @override
  Widget build(BuildContext context) => _RealmPage(
    title: ch.title,
    subtitle: ch.speaker.isEmpty ? 'الدروس والمحاضرات' : ch.speaker,
    children: (context, app) {
      final c = context.c;
      final tg = ch.telegramName != null;
      final items = app.content.lessons.where(
        (x) => x.series == ch.title || x.series == ch.id,
      );
      return [
        if (ch.about.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
            child: Text(
              app.num(ch.about),
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted, fontSize: 14, height: 1.6),
            ),
          ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF229ED9),
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => openChannel(context, ch),
          icon: const Icon(
            Icons.send_rounded,
            size: 18,
            textDirection: TextDirection.ltr,
          ),
          label: Text(
            tg ? 'الاستماع إلى الدروس في قناة تليجرام' : 'فتح الرابط',
          ),
        ),
        const SizedBox(height: 14),
        if (items.isNotEmpty) ...[
          const SecTitle('الدروس'),
          for (final x in items) _MediaCard(x),
        ],
      ];
    },
  );
}

class LessonsScreen extends StatefulWidget {
  const LessonsScreen({super.key});
  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  int tab = 0, by = 0;
  static const types = ['audio', 'video', 'link'];

  @override
  Widget build(BuildContext context) => _RealmPage(
    title: 'الدروس والمحاضرات',
    subtitle: 'من رحاب المسيد',
    children: (context, app) {
      final c = context.c;
      final list = app.content.lessons.where((x) => x.type == types[tab]);
      final groups = <String, List<MediaItem>>{};
      for (final x in list) {
        final key = [x.series, x.speaker, x.topic][by];
        groups.putIfAbsent(key.isEmpty ? 'أخرى' : key, () => []).add(x);
      }
      return [
        if (app.content.channels.isNotEmpty) ...[
          const SecTitle('سلاسل الدروس'),
          for (final ch in app.content.channels) _ChannelCard(ch),
          const Divider(),
        ],
        _Tabs(const ['صوتي', 'مرئي', 'روابط'], tab, (i) {
          setState(() => tab = i);
        }),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('تصنيف حسب  ', style: TextStyle(color: c.muted, fontSize: 13)),
            Flexible(
              child: _Tabs(const ['السلسلة', 'المحاضر', 'الموضوع'], by, (i) {
                setState(() => by = i);
              }),
            ),
          ],
        ),
        if (groups.isEmpty)
          const EmptyNote('لا دروس منشورة هنا بعد.\nاسحب إلى أسفل للتحديث.'),
        for (final g in groups.entries) ...[
          SecTitle(app.num(g.key)),
          for (final x in g.value) _MediaCard(x),
        ],
      ];
    },
  );
}

class SamaScreen extends StatefulWidget {
  const SamaScreen({super.key});
  @override
  State<SamaScreen> createState() => _SamaScreenState();
}

class _SamaScreenState extends State<SamaScreen> {
  /// القوائم: قيمة `kind` في ملف المحتوى واسمها المعروض.
  static const kinds = {
    'inshad': 'إنشاد',
    'madih': 'مديح',
    'qasaid': 'قصائد',
    'dhikr': 'ذكر',
  };

  /// القائمة المختارة؛ null = كل المقاطع.
  String? kind;
  bool onlyFavorites = false;

  @override
  Widget build(BuildContext context) => _RealmPage(
    title: 'السماع',
    subtitle: 'إنشاد ومدائح دينية',
    children: (context, app) {
      final c = context.c;
      final sama = app.content.sama;
      final keys = kinds.keys.toList();
      final hasFavorites = sama.any((x) => app.mediaFavorites.contains(x.id));
      final favorites = onlyFavorites && hasFavorites;
      final list = sama.where(
        (x) =>
            (kind == null || x.kind == kind) &&
            (!favorites || app.mediaFavorites.contains(x.id)),
      );
      return [
        const SecTitle('قوائم التشغيل'),
        _Tabs(
          kinds.values.toList(),
          kind == null ? -1 : keys.indexOf(kind!),
          (i) => setState(() => kind = kind == keys[i] ? null : keys[i]),
        ),
        // لا يظهر إلا لمن وضع مقطعًا في المفضلة.
        if (hasFavorites)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: c.greenText),
              onPressed: () => setState(() => onlyFavorites = !favorites),
              icon: Icon(
                favorites ? Icons.favorite : Icons.favorite_border,
                size: 18,
              ),
              label: Text(favorites ? 'عرض الكل' : 'المفضلة فقط'),
            ),
          ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          const EmptyNote('لا مقاطع هنا بعد.\nاسحب إلى أسفل للتحديث.'),
        for (final x in list) _MediaCard(x, favorite: true),
      ];
    },
  );
}

const _fbBlue = Color(0xFF1877F2);

/// صورة خبر؛ تحل أيقونة الأخبار محلها إن تعذّر تحميلها.
class _NewsImage extends StatelessWidget {
  final String url;
  final double? width, height;
  const _NewsImage(this.url, {this.width, this.height});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: width,
          height: height ?? 120,
          color: c.greenSoft,
          alignment: Alignment.center,
          child: LineIcon(Ic.news, color: c.greenText),
        ),
      ),
    );
  }
}

/// تعريف صفحة الأخبار وزر فتحها في فيسبوك.
class _NewsPageCard extends StatelessWidget {
  final NewsPage page;
  const _NewsPageCard(this.page);
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: LineIcon(Ic.news, color: c.greenText, size: 34)),
              const SizedBox(height: 8),
              Text(
                app.num(page.title),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: fTitle,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (page.about.isNotEmpty)
                Text(
                  app.num(page.about),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.muted, fontSize: 14, height: 1.6),
                ),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _fbBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => openExternal(context, page.url),
                icon: const Icon(Icons.facebook, size: 22),
                label: const Text('فتح الصفحة في فيسبوك'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});
  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  int tab = 0;
  static const tabs = ['الكل', 'الشيخ', 'المريدون', 'الطريقة'];

  @override
  Widget build(BuildContext context) => _RealmPage(
    title: 'أخبار المسيد',
    subtitle: 'الشيخ والمريدون وأخبار الطريقة',
    children: (context, app) {
      final c = context.c;
      final list = app.content.news
          .where((n) => tab == 0 || n.category == tabs[tab])
          .toList();
      final page = app.content.newsPage;
      final empty = app.content.news.isEmpty;
      return [
        if (page != null && empty) _NewsPageCard(page),
        // لا معنى للتصنيف ولا لتنبيه الفراغ ما دامت الصفحة وحدها هي المعروضة.
        if (!empty || page == null) ...[
          if (empty || app.content.news.any((n) => n.category.isNotEmpty)) ...[
            _Tabs(tabs, tab, (i) => setState(() => tab = i)),
            const SizedBox(height: 8),
          ],
          if (list.isEmpty)
            const EmptyNote('لا أخبار منشورة بعد.\nاسحب إلى أسفل للتحديث.'),
        ],
        for (final n in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                leading: n.image.isEmpty
                    ? LineIcon(Ic.news, color: c.greenText)
                    : _NewsImage(n.image, width: 72, height: 72),
                title: Text(
                  app.num(n.title),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: fTitle,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  app.num(
                    [n.category, n.date].where((x) => x.isNotEmpty).join(' · '),
                  ),
                  style: TextStyle(color: c.muted, fontSize: 12),
                ),
                onTap: () => push(context, NewsDetailScreen(item: n)),
              ),
            ),
          ),
        if (page != null && !empty)
          TextButton.icon(
            onPressed: () => openExternal(context, page.url),
            icon: const Icon(Icons.facebook, color: _fbBlue),
            label: const Text('المزيد في صفحة فيسبوك'),
          ),
      ];
    },
  );
}

class NewsDetailScreen extends StatelessWidget {
  final NewsItem item;
  const NewsDetailScreen({super.key, required this.item});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return Scaffold(
      body: Column(
        children: [
          GreenHeader(title: 'أخبار المسيد', subtitle: item.category),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                if (item.image.isNotEmpty) ...[
                  _NewsImage(item.image),
                  const SizedBox(height: 14),
                ],
                Text(
                  app.num(item.title),
                  style: const TextStyle(
                    fontFamily: fTitle,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (item.date.isNotEmpty)
                  Text(
                    app.num(item.date),
                    style: TextStyle(color: c.muted, fontSize: 12),
                  ),
                const SizedBox(height: 12),
                SelectableText(
                  app.num(item.body),
                  style: const TextStyle(fontSize: 16, height: 2),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () async {
                    final m = ScaffoldMessenger.of(context);
                    await Clipboard.setData(
                      ClipboardData(text: '${item.title}\n\n${item.body}'),
                    );
                    m.showSnackBar(
                      const SnackBar(content: Text('نُسخ الخبر للمشاركة')),
                    );
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('نسخ للمشاركة'),
                ),
                if (item.url.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => openExternal(context, item.url),
                    icon: const Icon(Icons.facebook, color: _fbBlue),
                    label: const Text('عرض المنشور في فيسبوك'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
