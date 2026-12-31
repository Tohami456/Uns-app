import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// مادة من الدروس أو السماع.
class MediaItem {
  final String id, title, type, url;
  final String speaker, series, topic, kind, date;

  /// ناظم القصيدة، إن ذُكر.
  final String poet;

  /// الحجم التقريبي بالميغابايت ليُعرض قبل التنزيل؛ 0 إن لم يُذكر.
  final int sizeMb;
  const MediaItem({
    required this.id,
    required this.title,
    required this.type,
    required this.url,
    this.speaker = '',
    this.series = '',
    this.topic = '',
    this.kind = '',
    this.date = '',
    this.poet = '',
    this.sizeMb = 0,
  });

  /// ملف صوتي يشغَّل داخل التطبيق؛ غيره يفتح خارجه.
  bool get playable => type == 'audio';

  /// رابط التشغيل. نسخة الويب تأخذ ملفات content/audio من موقعها نفسه، لأن
  /// رابط المستودع لا يصرّح بأن الملف صوت فقد يرفضه سفاري.
  Uri streamUri({bool web = kIsWeb, Uri? base}) {
    if (web) {
      for (final root in contentRoots) {
        if (url.startsWith('${root}audio/')) {
          return (base ?? Uri.base).resolve(url.substring(root.length));
        }
      }
    }
    return Uri.parse(url);
  }

  static MediaItem? fromJson(Object? j) {
    if (j is! Map) return null;
    String f(String k) => j[k] is String ? (j[k] as String).trim() : '';
    final url = f('url');
    if (f('title').isEmpty || !url.startsWith('https://')) return null;
    return MediaItem(
      id: f('id').isEmpty ? url : f('id'),
      title: f('title'),
      type: f('type').isEmpty ? 'link' : f('type'),
      url: url,
      speaker: f('speaker').isEmpty ? f('performer') : f('speaker'),
      series: f('series'),
      topic: f('topic'),
      kind: f('kind'),
      date: f('date'),
      poet: f('poet'),
      sizeMb: j['sizeMb'] is int ? j['sizeMb'] as int : 0,
    );
  }
}

/// قناة دروس تُفتح في تليجرام أو غيره.
class Channel {
  final String id, title, about, url, speaker;
  const Channel({
    required this.id,
    required this.title,
    required this.url,
    this.about = '',
    this.speaker = '',
  });

  /// اسم القناة في تليجرام إن كان الرابط من t.me.
  String? get telegramName {
    final u = Uri.tryParse(url);
    if (u == null || (u.host != 't.me' && u.host != 'telegram.me')) return null;
    final seg = u.pathSegments.where((x) => x.isNotEmpty && x != 's').toList();
    return seg.isEmpty ? null : seg.first;
  }

  static Channel? fromJson(Object? j) {
    if (j is! Map) return null;
    String f(String k) => j[k] is String ? (j[k] as String).trim() : '';
    final url = f('url');
    if (f('title').isEmpty || !url.startsWith('https://')) return null;
    return Channel(
      id: f('id').isEmpty ? url : f('id'),
      title: f('title'),
      url: url,
      about: f('about'),
      speaker: f('speaker'),
    );
  }
}

/// صفحة الأخبار على فيسبوك، تُفتح خارج التطبيق.
class NewsPage {
  final String title, about, url;
  const NewsPage({required this.title, required this.url, this.about = ''});

  static NewsPage? fromJson(Object? j) {
    if (j is! Map) return null;
    String f(String k) => j[k] is String ? (j[k] as String).trim() : '';
    if (f('title').isEmpty || !f('url').startsWith('https://')) return null;
    return NewsPage(title: f('title'), about: f('about'), url: f('url'));
  }
}

class NewsItem {
  final String id, title, body, category, date;

  /// رابط المنشور وصورته، لما جاء من صفحة فيسبوك.
  final String url, image;
  const NewsItem({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.date,
    this.url = '',
    this.image = '',
  });

  static NewsItem? fromJson(Object? j) {
    if (j is! Map) return null;
    String f(String k) => j[k] is String ? (j[k] as String).trim() : '';
    String link(String k) => f(k).startsWith('https://') ? f(k) : '';
    if (f('title').isEmpty) return null;
    return NewsItem(
      id: f('id').isEmpty ? f('title') : f('id'),
      title: f('title'),
      body: f('body'),
      category: f('category'),
      date: f('date'),
      url: link('url'),
      image: link('image'),
    );
  }
}

/// وصية منسوبة إلى شيخ. الأسطر الفارغة تفصل الفقرات، و*** تفصل شطري البيت.
class Wasiyya {
  final String id, sheikh, title, body, source;
  const Wasiyya({
    required this.id,
    required this.sheikh,
    required this.title,
    required this.body,
    this.source = '',
  });

  static Wasiyya? fromJson(Object? j) {
    if (j is! Map) return null;
    String f(String k) => j[k] is String ? (j[k] as String).trim() : '';
    // لا تُقبل وصية بلا نسبة.
    if (f('sheikh').isEmpty || f('title').isEmpty || f('body').isEmpty) {
      return null;
    }
    return Wasiyya(
      id: f('id').isEmpty ? '${f('sheikh')}|${f('title')}' : f('id'),
      sheikh: f('sheikh'),
      title: f('title'),
      body: f('body'),
      source: f('source'),
    );
  }

  static List<Wasiyya> parseList(String raw) => [
    for (final x in (jsonDecode(raw) as Map)['wasaya'] as List) ?fromJson(x),
  ];
}

class Content {
  final List<MediaItem> lessons, sama;
  final List<Wasiyya> wasaya;
  final List<Channel> channels;

  /// الأحدث أولًا.
  final List<NewsItem> news;
  final NewsPage? newsPage;
  const Content({
    this.lessons = const [],
    this.sama = const [],
    this.news = const [],
    this.wasaya = const [],
    this.channels = const [],
    this.newsPage,
  });

  /// المحتوى نفسه ومعه أخبار صفحة فيسبوك.
  Content withNews(List<NewsItem> page) => Content(
    lessons: lessons,
    sama: sama,
    wasaya: wasaya,
    channels: channels,
    newsPage: newsPage,
    news: [...news, ...page]..sort((a, b) => b.date.compareTo(a.date)),
  );

  /// يرمي [FormatException] إن لم يكن النص ملف محتوى صالحًا.
  factory Content.parse(String raw) {
    final j = jsonDecode(raw);
    if (j is! Map) throw const FormatException('content');
    List<T> list<T>(String k, T? Function(Object?) f) => [
      for (final x in (j[k] is List ? j[k] as List : const []))
        if (f(x) case final T v) v,
    ];
    return Content(
      lessons: list('lessons', MediaItem.fromJson),
      sama: list('sama', MediaItem.fromJson),
      wasaya: list('wasaya', Wasiyya.fromJson),
      channels: list('channels', Channel.fromJson),
      newsPage: NewsPage.fromJson(j['newsPage']),
      news: list('news', NewsItem.fromJson)
        ..sort((a, b) => b.date.compareTo(a.date)),
    );
  }
}

/// مجلد المحتوى في المستودع: باسمه الجديد ثم القديم، فيعمل قبل إعادة تسميته وبعدها.
const contentRoots = [
  'https://raw.githubusercontent.com/Tohami456/Ons-app/main/content/',
  'https://raw.githubusercontent.com/Tohami456/Uns-app/main/content/',
];

/// أخبار صفحة فيسبوك، يجدّدها `.github/workflows/news.yml`.
const pageNewsUrl =
    'https://github.com/Tohami456/Uns-app/releases/download/news/news.json';

abstract final class ContentStore {
  static List<NewsItem> _savedPageNews(SharedPreferences sp) {
    try {
      return Content.parse(sp.getString('pageNews') ?? '{}').news;
    } catch (_) {
      return const [];
    }
  }

  static Future<List<NewsItem>> _pageNews(SharedPreferences sp) async {
    try {
      final r = await http
          .get(Uri.parse(pageNewsUrl))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) {
        final text = utf8.decode(r.bodyBytes);
        final news = Content.parse(text).news;
        await sp.setString('pageNews', text);
        return news;
      }
    } catch (_) {}
    return _savedPageNews(sp);
  }

  /// آخر نسخة محفوظة، وإلا المرفقة مع التطبيق.
  static Future<Content> local(SharedPreferences sp) async =>
      (await _localBase(sp)).withNews(_savedPageNews(sp));

  static Future<Content?> remote(SharedPreferences sp) async {
    final (base, page) = await (_remoteBase(sp), _pageNews(sp)).wait;
    return base?.withNews(page);
  }

  static Future<Content> _localBase(SharedPreferences sp) async {
    try {
      final cached = sp.getString('content');
      if (cached != null) return Content.parse(cached);
    } catch (_) {}
    try {
      return Content.parse(await rootBundle.loadString('content/content.json'));
    } catch (_) {
      return const Content();
    }
  }

  static Future<Content?> _remoteBase(SharedPreferences sp) async {
    for (final root in contentRoots) {
      try {
        final r = await http
            .get(Uri.parse('${root}content.json'))
            .timeout(const Duration(seconds: 10));
        if (r.statusCode != 200) continue;
        final text = utf8.decode(r.bodyBytes);
        final c = Content.parse(text);
        await sp.setString('content', text);
        return c;
      } catch (_) {}
    }
    return null;
  }
}

/// في «الدروس» مادة أو قناة منشورة؟
bool hasLessons(Content c) => c.lessons.isNotEmpty || c.channels.isNotEmpty;

/// في «من رحاب المسيد» شيء منشور؟ وإلا لم يُعرض القسم.
bool realmHasContent(Content c) =>
    hasLessons(c) || c.sama.isNotEmpty || hasNews(c);

/// في «أخبار المسيد» خبر أو صفحة منشورة؟
bool hasNews(Content c) => c.news.isNotEmpty || c.newsPage != null;
