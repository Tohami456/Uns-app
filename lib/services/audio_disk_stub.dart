import 'package:http/http.dart' as http;

import 'audio_files.dart';

AudioDisk platformAudioDisk() => _WebDisk();

class _WebDisk implements AudioDisk {
  @override
  bool get canSave => false;
  @override
  Future<Map<String, String>> list() async => {};
  @override
  Future<String> save(
    String name,
    http.StreamedResponse from,
    void Function(int) onBytes,
  ) => throw UnsupportedError('web');
  @override
  Future<void> delete(String name) async {}
}
