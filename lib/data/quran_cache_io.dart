import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'quran.dart';

QuranCache platformQuranCache() => _FileCache();

/// ملف لكل سورة في مجلد التطبيق.
class _FileCache implements QuranCache {
  Future<Directory> _dir() async => Directory(
    '${(await getApplicationSupportDirectory()).path}/quran',
  ).create(recursive: true);

  static String _name(int n) => '${'$n'.padLeft(3, '0')}.json';

  @override
  Future<Uint8List?> read(int n) async {
    final f = File('${(await _dir()).path}/${_name(n)}');
    return await f.exists() ? await f.readAsBytes() : null;
  }

  @override
  Future<void> write(int n, List<int> bytes) async {
    final path = '${(await _dir()).path}/${_name(n)}';
    final part = await File('$path.part').writeAsBytes(bytes, flush: true);
    await part.rename(path);
  }

  @override
  Future<Set<int>> saved() async => {
    await for (final f in (await _dir()).list())
      if (f.path.endsWith('.json'))
        ?int.tryParse(f.uri.pathSegments.last.split('.').first),
  };
}
