import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/content.dart';
import 'audio_disk_stub.dart' if (dart.library.io) 'audio_disk_io.dart';

// المقاطع الصوتية لا تُضمَّن في التطبيق: تُشغَّل من رابطها، ولمن شاء أن
// يُنزّلها إلى جهازه فتعمل دون إنترنت، وأن يحذفها متى أراد.

/// مكان حفظ المقاطع على الجهاز.
abstract class AudioDisk {
  /// على الويب لا يُحفظ شيء داخل التطبيق.
  bool get canSave;

  /// أسماء الملفات المحفوظة كاملةً، ومسار كل منها.
  Future<Map<String, String>> list();

  /// يحفظ الملف كاملًا أو لا يحفظ منه شيئًا، ويُرجع مساره.
  Future<String> save(
    String name,
    http.StreamedResponse from,
    void Function(int bytes) onBytes,
  );
  Future<void> delete(String name);
}

class AudioFiles extends ChangeNotifier {
  AudioFiles({AudioDisk? disk, http.Client Function()? client})
    : _disk = disk ?? platformAudioDisk(),
      _client = client ?? http.Client.new;

  static AudioFiles instance = AudioFiles();

  final AudioDisk _disk;
  final http.Client Function() _client;
  Map<String, String> _saved = {};
  final _progress = <String, double>{};
  Future<void>? _ready;

  bool get canSave => _disk.canSave;

  /// اسم ثابت للمقطع على الجهاز، من آخر رابطه.
  static String nameOf(MediaItem m) =>
      Uri.parse(m.url).path.split('/').last.replaceAll(RegExp(r'[^\w.\-]'), '_');

  /// يقرأ ما حُفظ من قبل، مرة واحدة.
  Future<void> load() => _ready ??= () async {
    try {
      _saved = await _disk.list();
    } catch (_) {}
    notifyListeners();
  }();

  String? pathOf(MediaItem m) => _saved[nameOf(m)];
  bool isSaved(MediaItem m) => pathOf(m) != null;

  /// نسبة التنزيل الجاري (0..1)، أو null إن لم يكن جاريًا.
  double? progressOf(MediaItem m) => _progress[nameOf(m)];

  /// يُنزّل المقطع؛ يُرجع false إن تعذّر.
  Future<bool> download(MediaItem m) async {
    final name = nameOf(m);
    if (_progress.containsKey(name)) return true;
    _progress[name] = 0;
    notifyListeners();
    final client = _client();
    try {
      await load();
      final r = await client
          .send(http.Request('GET', Uri.parse(m.url)))
          .timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      final total = r.contentLength ?? m.sizeMb * 1000 * 1000;
      _saved[name] = await _disk.save(name, r, (got) {
        final p = total <= 0 ? 0.0 : (got / total).clamp(0, 1).toDouble();
        // تحديث الشاشة عند كل جزء من مئة، لا عند كل دفعة بيانات.
        if (p - _progress[name]! >= .01) {
          _progress[name] = p;
          notifyListeners();
        }
      });
      return true;
    } catch (_) {
      return false;
    } finally {
      client.close();
      _progress.remove(name);
      notifyListeners();
    }
  }

  Future<void> delete(MediaItem m) async {
    await _disk.delete(nameOf(m));
    _saved.remove(nameOf(m));
    notifyListeners();
  }
}
