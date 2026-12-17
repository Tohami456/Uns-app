import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../services/player.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import 'more.dart';

String _clock(AppState app, Duration d) {
  String two(int x) => x.toString().padLeft(2, '0');
  final h = d.inHours;
  return app.num(
    '${h > 0 ? '$h:' : ''}${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}',
  );
}

/// زر التشغيل والإيقاف، يتابع حالة المشغّل.
class _PlayButton extends StatelessWidget {
  final double size;
  const _PlayButton({required this.size});
  @override
  Widget build(BuildContext context) {
    final hub = AudioHub.instance;
    final c = context.c;
    return StreamBuilder<PlayerState>(
      stream: hub.player.playerStateStream,
      builder: (context, snap) {
        final playing =
            (snap.data?.playing ?? false) &&
            snap.data?.processingState != ProcessingState.completed;
        return IconButton(
          tooltip: playing ? 'إيقاف' : 'تشغيل',
          onPressed: hub.loading ? null : hub.toggle,
          style: IconButton.styleFrom(
            backgroundColor: c.green,
            foregroundColor: Colors.white,
            fixedSize: Size(size, size),
            side: BorderSide(color: c.accent, width: size > 60 ? 4 : 0),
          ),
          icon: hub.loading
              ? const CircularProgressIndicator(color: Colors.white)
              : Icon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: size * .55,
                  textDirection: TextDirection.ltr,
                ),
        );
      },
    );
  }
}

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AudioHub.instance,
    builder: (context, _) {
      final item = AudioHub.instance.item;
      if (item == null) return const SizedBox.shrink();
      return SafeArea(
        top: false,
        child: Card(
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
          child: ListTile(
            leading: const _PlayButton(size: 44),
            title: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: fTitle,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            trailing: IconButton(
              tooltip: 'إغلاق المشغّل',
              onPressed: AudioHub.instance.close,
              icon: const Icon(Icons.close),
            ),
            onTap: () => push(context, const PlayerScreen()),
          ),
        ),
      );
    },
  );
}

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final hub = AudioHub.instance;
    return Scaffold(
      body: ListenableBuilder(
        listenable: hub,
        builder: (context, _) {
          final item = hub.item;
          return Column(
            children: [
              const GreenHeader(title: 'المشغل'),
              Expanded(
                child: item == null
                    ? Center(
                        child: Text(
                          'لا يوجد مقطع',
                          style: TextStyle(color: c.muted),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          Center(
                            child: Container(
                              width: 190,
                              height: 190,
                              padding: const EdgeInsets.all(26),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(36),
                                gradient: RadialGradient(
                                  colors: [c.green, c.greenDeep],
                                ),
                              ),
                              child: const WordLogo(height: 140),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            app.num(item.title),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            item.speaker,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.muted, fontSize: 13),
                          ),
                          if (hub.error != null)
                            Text(
                              hub.error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: c.danger),
                            ),
                          const _Position(),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                OutlinedButton(
                                  onPressed: () => hub.skip(-15),
                                  child: Text('−${app.num(15)}'),
                                ),
                                const _PlayButton(size: 80),
                                OutlinedButton(
                                  onPressed: () => hub.skip(30),
                                  child: Text('+${app.num(30)}'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: hub.nextSpeed,
                                icon: const Icon(Icons.speed),
                                label: Text(
                                  'السرعة ${app.num(hub.player.speed)}×',
                                ),
                              ),
                              const SizedBox(width: 10),
                              PopupMenuButton<int>(
                                onSelected: hub.setSleep,
                                itemBuilder: (_) => [
                                  for (final m in [0, 15, 30, 60])
                                    PopupMenuItem(
                                      value: m,
                                      child: Text(
                                        m == 0
                                            ? 'بلا مؤقت'
                                            : 'بعد ${app.num(m)} دقيقة',
                                      ),
                                    ),
                                ],
                                child: Chip(
                                  avatar: const Icon(Icons.bedtime_outlined),
                                  label: Text(
                                    hub.sleepMinutes == 0
                                        ? 'مؤقت النوم'
                                        : 'يتوقف بعد ${app.num(hub.sleepMinutes)} د',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Position extends StatelessWidget {
  const _Position();
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = AudioHub.instance.player;
    return StreamBuilder<Duration>(
      stream: p.positionStream,
      builder: (context, snap) {
        final total = p.duration ?? Duration.zero;
        var at = snap.data ?? p.position;
        if (at > total) at = total;
        return Column(
          children: [
            Slider(
              value: at.inMilliseconds.toDouble(),
              max: total.inMilliseconds.toDouble().clamp(1, double.infinity),
              onChanged: (v) => p.seek(Duration(milliseconds: v.round())),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Text(_clock(app, at)), Text(_clock(app, total))],
            ),
            const SizedBox(height: 10),
          ],
        );
      },
    );
  }
}
