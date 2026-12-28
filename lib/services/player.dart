import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/content.dart';
import 'audio_files.dart';

const speeds = [1.0, 1.25, 1.5, 2.0, 0.75];

/// مشغّل واحد للتطبيق، فيستمر الصوت أثناء التنقل بين الصفحات.
class AudioHub extends ChangeNotifier {
  AudioHub._();
  static final instance = AudioHub._();

  AudioPlayer? _player;
  AudioPlayer get player => _player ??= AudioPlayer();

  MediaItem? item;
  bool loading = false;
  String? error;
  int sleepMinutes = 0;
  Timer? _sleep;

  Future<void> play(MediaItem m) async {
    if (item?.url == m.url && error == null) {
      if (!loading && !player.playing) unawaited(toggle());
      return;
    }
    item = m;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final files = AudioFiles.instance;
      await files.load();
      final saved = files.pathOf(m);
      if (saved != null) {
        await player.setFilePath(saved);
      } else {
        await player.setUrl('${m.streamUri()}');
      }
      if (item != m) return;
      loading = false;
      notifyListeners();
      unawaited(player.play());
    } catch (_) {
      if (item != m) return;
      loading = false;
      error = 'تعذّر تشغيل الملف، تحقق من الاتصال.';
      notifyListeners();
    }
  }

  Future<void> toggle() async {
    if (player.playing && player.processingState != ProcessingState.completed) {
      await player.pause();
      return;
    }
    if (player.processingState == ProcessingState.completed) {
      await player.seek(Duration.zero);
    }
    unawaited(player.play());
  }

  Future<void> skip(int seconds) async {
    var to = player.position + Duration(seconds: seconds);
    final end = player.duration;
    if (to < Duration.zero) to = Duration.zero;
    if (end != null && to > end) to = end;
    await player.seek(to);
  }

  Future<void> nextSpeed() async {
    final i = speeds.indexOf(player.speed);
    await player.setSpeed(speeds[(i + 1) % speeds.length]);
    notifyListeners();
  }

  void setSleep(int minutes) {
    _sleep?.cancel();
    sleepMinutes = minutes;
    if (minutes > 0) {
      _sleep = Timer(Duration(minutes: minutes), () {
        sleepMinutes = 0;
        player.pause();
        notifyListeners();
      });
    }
    notifyListeners();
  }

  Future<void> close() async {
    setSleep(0);
    item = null;
    notifyListeners();
    await _player?.stop();
  }
}
