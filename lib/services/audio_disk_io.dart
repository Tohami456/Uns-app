import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'audio_files.dart';

AudioDisk platformAudioDisk() => FileAudioDisk(
  () async => Directory(
    '${(await getApplicationSupportDirectory()).path}/audio',
  ),
);

/// ملفات في مجلد التطبيق الدائم (لا مجلد المؤقتات الذي قد يُفرَّغ).
class FileAudioDisk implements AudioDisk {
  final Future<Directory> Function() dir;
  FileAudioDisk(this.dir);

  static const _part = '.part';

  @override
  bool get canSave => true;

  @override
  Future<Map<String, String>> list() async {
    final d = await dir();
    if (!await d.exists()) return {};
    final out = <String, String>{};
    await for (final f in d.list()) {
      if (f is! File) continue;
      if (f.path.endsWith(_part)) {
        // بقية تنزيل انقطع بإغلاق التطبيق.
        await f.delete();
      } else {
        out[f.uri.pathSegments.last] = f.path;
      }
    }
    return out;
  }

  @override
  Future<String> save(
    String name,
    http.StreamedResponse from,
    void Function(int bytes) onBytes,
  ) async {
    final d = await (await dir()).create(recursive: true);
    final path = '${d.path}/$name';
    final part = File('$path$_part');
    try {
      final sink = part.openWrite();
      var got = 0;
      try {
        await for (final chunk in from.stream.timeout(
          const Duration(seconds: 30),
        )) {
          sink.add(chunk);
          got += chunk.length;
          onBytes(got);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      if (from.contentLength != null && got != from.contentLength) {
        throw Exception('انقطع التنزيل');
      }
      await part.rename(path);
      return path;
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    }
  }

  @override
  Future<void> delete(String name) async {
    final f = File('${(await dir()).path}/$name');
    if (await f.exists()) await f.delete();
  }
}
