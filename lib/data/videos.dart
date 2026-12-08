import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'content.dart';

/// مقطع من قناة البروفيسور الشيخ الفاتح على يوتيوب.
class Video {
  final String id, title, date;
  const Video(this.id, this.title, this.date);

  String get url => 'https://www.youtube.com/watch?v=$id';
  String get thumb => 'https://i.ytimg.com/vi/$id/mqdefault.jpg';

  static Video? fromJson(Object? j) {
    if (j is! Map) return null;
    String f(String k) => j[k] is String ? (j[k] as String).trim() : '';
    if (f('id').isEmpty || f('title').isEmpty) return null;
    return Video(f('id'), f('title'), f('date'));
  }
}

class VideoFeed {
  final String channelUrl;

  /// الأحدث أولًا، كما في الملف.
  final List<Video> videos;
  const VideoFeed({
    this.channelUrl = 'https://www.youtube.com/@fatehna1',
    this.videos = const [],
  });

  factory VideoFeed.parse(String raw) {
    final j = jsonDecode(raw);
    if (j is! Map || j['videos'] is! List) {
      throw const FormatException('videos');
    }
    final ch = j['channel'];
    final url = ch is Map && ch['url'] is String ? ch['url'] as String : '';
    return VideoFeed(
      channelUrl: url.startsWith('https://')
          ? url
          : 'https://www.youtube.com/@fatehna1',
      videos: [
        for (final x in j['videos'] as List)
          if (Video.fromJson(x) case final Video v) v,
      ],
    );
  }
}

/// القائمة يحدّثها المستودع يوميًا (content/videos.json)، فتظهر المقاطع الجديدة دون نسخة جديدة من التطبيق.
abstract final class VideoStore {
  static const _key = 'videos';

  static Future<VideoFeed> local() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final cached = sp.getString(_key);
      if (cached != null) return VideoFeed.parse(cached);
    } catch (_) {}
    try {
      return VideoFeed.parse(
        await rootBundle.loadString('content/videos.json'),
      );
    } catch (_) {
      return const VideoFeed();
    }
  }

  static Future<VideoFeed?> remote() async {
    for (final root in contentRoots) {
      try {
        final r = await http
            .get(Uri.parse('${root}videos.json'))
            .timeout(const Duration(seconds: 15));
        if (r.statusCode != 200) continue;
        final text = utf8.decode(r.bodyBytes);
        final feed = VideoFeed.parse(text);
        if (feed.videos.isEmpty) continue;
        final sp = await SharedPreferences.getInstance();
        await sp.setString(_key, text);
        return feed;
      } catch (_) {}
    }
    return null;
  }
}
