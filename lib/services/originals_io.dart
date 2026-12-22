import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'originals.dart';

OriginalStore platformOriginalStore() => _FileStore();

/// ملفات الأصول في مجلد التطبيق الدائم (لا مجلد المؤقتات الذي قد يُفرَّغ).
class _FileStore implements OriginalStore {
  @override
  bool get canSave => true;

  Future<File> _file(OriginalPdf pdf) async {
    final dir = await Directory(
      '${(await getApplicationSupportDirectory()).path}/originals',
    ).create(recursive: true);
    return File('${dir.path}/${pdf.file}');
  }

  @override
  Future<String?> path(OriginalPdf pdf) async {
    final f = await _file(pdf);
    return await f.exists() ? f.path : null;
  }

  @override
  Future<void> delete(OriginalPdf pdf) async {
    final f = await _file(pdf);
    if (await f.exists()) await f.delete();
  }

  /// التحميلات الجارية، ومن ينتظر تقدّم كل منها.
  final _running = <String, Future<String>>{};
  final _listeners = <String, void Function(double)>{};

  @override
  Future<String> download(OriginalPdf pdf, void Function(double) onProgress) {
    _listeners[pdf.file] = onProgress;
    return _running[pdf.file] ??= _fetch(pdf).whenComplete(() {
      _running.remove(pdf.file);
      _listeners.remove(pdf.file);
    });
  }

  Future<String> _fetch(OriginalPdf pdf) async {
    final f = await _file(pdf);
    final part = File('${f.path}.part');
    final client = http.Client();
    try {
      final r = await openOriginal(client, pdf);
      final total = r.contentLength ?? pdf.sizeMb * 1024 * 1024;
      final sink = part.openWrite();
      var got = 0;
      try {
        await for (final chunk in r.stream) {
          sink.add(chunk);
          got += chunk.length;
          _listeners[pdf.file]?.call((got / total).clamp(0, 1).toDouble());
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      if (r.contentLength != null && got != r.contentLength) {
        throw Exception('انقطع التحميل');
      }
      await part.rename(f.path);
      return f.path;
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    } finally {
      client.close();
    }
  }
}
