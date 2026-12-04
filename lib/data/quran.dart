import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'quran_cache_stub.dart' if (dart.library.io) 'quran_cache_io.dart';

/// بيانات سورة في الفهرس المرفق مع التطبيق؛ آياتها تُنزَّل عند أول فتح.
class Surah {
  final int n, ayat;
  final String name;
  final bool makki;

  /// بصمة ملف السورة، فلا يُقبل ملف تغيّر منه حرف.
  final String sha;
  const Surah({
    required this.n,
    required this.name,
    required this.ayat,
    required this.makki,
    required this.sha,
  });

  String get fileName => '${'$n'.padLeft(3, '0')}.json';

  factory Surah.fromJson(Map j) => Surah(
    n: j['n'] as int,
    name: j['name'] as String,
    ayat: j['ayat'] as int,
    makki: j['makki'] == true,
    sha: j['sha'] as String,
  );
}

class QuranIndex {
  final String basmala;
  final List<Surah> surahs;
  const QuranIndex({this.basmala = '', this.surahs = const []});

  factory QuranIndex.parse(String raw) {
    final j = jsonDecode(raw) as Map;
    return QuranIndex(
      basmala: j['basmala'] as String,
      surahs: [for (final s in j['surahs'] as List) Surah.fromJson(s as Map)],
    );
  }
}

/// مكان حفظ السور المنزَّلة.
abstract class QuranCache {
  Future<Uint8List?> read(int n);
  Future<void> write(int n, List<int> bytes);
  Future<Set<int>> saved();
}

class MemoryQuranCache implements QuranCache {
  final Map<int, Uint8List> files = {};
  @override
  Future<Uint8List?> read(int n) async => files[n];
  @override
  Future<void> write(int n, List<int> bytes) async =>
      files[n] = Uint8List.fromList(bytes);
  @override
  Future<Set<int>> saved() async => files.keys.toSet();
}

typedef QuranFetch = Future<List<int>?> Function(Uri url);

Future<List<int>?> _httpFetch(Uri url) async {
  try {
    final r = await http.get(url).timeout(const Duration(seconds: 20));
    return r.statusCode == 200 ? r.bodyBytes : null;
  } catch (_) {
    return null;
  }
}

class QuranUnavailable implements Exception {
  const QuranUnavailable();
}

class QuranStore {
  static const base =
      'https://raw.githubusercontent.com/Tohami456/Uns-app/main/content/quran/';

  final QuranCache cache;
  final QuranFetch fetch;
  QuranStore({QuranCache? cache, QuranFetch? fetch})
    : cache = cache ?? platformQuranCache(),
      fetch = fetch ?? _httpFetch;

  /// آيات الملف إن طابق بصمة السورة، وإلا لا شيء.
  static List<String>? verify(Surah s, List<int> bytes) {
    if (sha256.convert(bytes).toString() != s.sha) return null;
    final j = jsonDecode(utf8.decode(bytes)) as Map;
    final ayat = List<String>.from(j['ayat'] as List);
    return ayat.length == s.ayat ? ayat : null;
  }

  Future<Set<int>> saved() async {
    try {
      return await cache.saved();
    } catch (_) {
      return {};
    }
  }

  /// من الجهاز إن سبق تنزيلها، وإلا من الشبكة ثم تُحفظ.
  Future<List<String>> load(Surah s) async {
    try {
      final kept = await cache.read(s.n);
      if (kept != null) {
        final ayat = verify(s, kept);
        if (ayat != null) return ayat;
      }
    } catch (_) {}
    final bytes = await fetch(Uri.parse('$base${s.fileName}'));
    final ayat = bytes == null ? null : verify(s, bytes);
    if (ayat == null) throw const QuranUnavailable();
    try {
      await cache.write(s.n, bytes!);
    } catch (_) {}
    return ayat;
  }
}
