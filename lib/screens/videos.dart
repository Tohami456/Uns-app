import 'package:material_ui/material_ui.dart';

import '../data/videos.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import 'diwan.dart' show normalizeAr;
import 'media.dart' show openExternal;

/// فيديوهات قناة البروفيسور الشيخ الفاتح على يوتيوب.
class VideosScreen extends StatefulWidget {
  const VideosScreen({super.key});
  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends State<VideosScreen> {
  VideoFeed feed = const VideoFeed();
  bool loading = true;
  String q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final local = await VideoStore.local();
    if (mounted) setState(() => feed = local);
    await _refresh();
  }

  Future<bool> _refresh() async {
    final r = await VideoStore.remote();
    if (!mounted) return r != null;
    setState(() {
      if (r != null) feed = r;
      loading = false;
    });
    return r != null;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final nq = normalizeAr(q.trim());
    final list = nq.isEmpty
        ? feed.videos
        : [
            for (final v in feed.videos)
              if (normalizeAr(v.title).contains(nq)) v,
          ];
    return Scaffold(
      body: Column(
        children: [
          const GreenHeader(
            title: 'فيديوهات',
            subtitle: 'قناة البروفيسور الشيخ الفاتح على يوتيوب',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'ابحث في عناوين المقاطع',
                isDense: true,
                filled: true,
                fillColor: c.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: c.line),
                ),
              ),
              onChanged: (v) => setState(() => q = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    feed.videos.isEmpty
                        ? (loading ? 'جارٍ التحميل…' : 'تعذّر تحميل المقاطع')
                        : nq.isEmpty
                        ? '${app.num(feed.videos.length)} مقطعًا'
                        : 'النتائج (${app.num(list.length)})',
                    style: TextStyle(color: c.muted, fontSize: 13),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => openExternal(context, feed.channelUrl),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('القناة على يوتيوب'),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                final m = ScaffoldMessenger.of(context);
                if (!await _refresh()) {
                  m.showSnackBar(
                    const SnackBar(content: Text('تعذّر التحديث الآن')),
                  );
                }
              },
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                itemCount: list.length,
                itemBuilder: (_, i) => VideoTile(video: list[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VideoTile extends StatelessWidget {
  final Video video;
  const VideoTile({super.key, required this.video});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openExternal(context, video.url),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 136,
                  height: 76.5,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        video.thumb,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => ColoredBox(
                          color: c.greenSoft,
                          child: Icon(Icons.smart_display, color: c.greenText),
                        ),
                      ),
                      const Center(
                        child: CircleAvatar(
                          radius: 15,
                          backgroundColor: Color(0xAA000000),
                          child: Icon(
                            Icons.play_arrow,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video.title
                          .replaceAll('#', '')
                          .replaceAll(RegExp(r'\s+'), ' ')
                          .trim(),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: fTitle,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        height: 1.5,
                      ),
                    ),
                    if (video.date.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          app.num(video.date),
                          style: TextStyle(color: c.muted, fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
