import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ons/data/content.dart';
import 'package:ons/services/audio_disk_io.dart';
import 'package:ons/services/audio_files.dart';

void main() {
  const item = MediaItem(
    id: 'a',
    title: 'مقطع',
    type: 'audio',
    url: 'https://example.com/x/a.m4a',
  );
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('audio'));
  tearDown(() => dir.deleteSync(recursive: true));

  AudioFiles files(http.StreamedResponse Function() reply) => AudioFiles(
    disk: FileAudioDisk(() async => dir),
    client: () => MockClient.streaming((_, _) async => reply()),
  );

  test('a clip is kept after download, found on restart, then deleted', () async {
    final f = files(
      () => http.StreamedResponse(
        Stream.fromIterable([
          [1, 2],
          [3, 4],
        ]),
        200,
        contentLength: 4,
      ),
    );
    await f.load();
    expect(f.isSaved(item), isFalse);
    expect(await f.download(item), isTrue);
    expect(File(f.pathOf(item)!).readAsBytesSync(), [1, 2, 3, 4]);
    expect(f.progressOf(item), isNull);

    final again = files(() => throw StateError('no network'));
    await again.load();
    expect(again.isSaved(item), isTrue);
    await again.delete(item);
    expect(again.isSaved(item), isFalse);
    expect(dir.listSync(), isEmpty);
  });

  test('a cut or refused download leaves nothing behind', () async {
    for (final r in [
      () => http.StreamedResponse(Stream.value([1]), 200, contentLength: 4),
      () => http.StreamedResponse(Stream.value([1]), 404),
    ]) {
      final f = files(r);
      expect(await f.download(item), isFalse);
      expect(f.isSaved(item), isFalse);
      expect(f.progressOf(item), isNull);
      expect(dir.listSync(), isEmpty);
    }
  });

  test('every hosted clip exists, states its size, and is not bundled', () {
    final c = Content.parse(File('content/content.json').readAsStringSync());
    final burda = c.sama.singleWhere((x) => x.id == 'burda-alfatih');
    expect(burda.kind, 'inshad');
    expect(burda.title, 'بردة البوصيري');
    expect(burda.poet, 'الشيخ شرف الدين محمد البوصيري');
    expect(burda.speaker, 'الشيخ الفاتح محمد عثمان الزبير');
    final tamadur = c.sama.singleWhere((x) => x.id == 'tamadur-idris');
    expect(tamadur.kind, 'inshad');
    expect(tamadur.speaker, 'الشيخ إدريس حمد');
    expect(tamadur.poet, 'الزمخشري');
    final zarjun = c.sama.singleWhere((x) => x.id == 'zarjun-abna-alfatih');
    expect(zarjun.kind, 'qasaid');
    expect(zarjun.speaker, 'أبناء البروفيسور الشيخ الفاتح');
    final zur = c.sama.singleWhere((x) => x.id == 'zur-man-hunak-mustafa');
    expect(zur.kind, 'inshad');
    expect(zur.speaker, 'الشيخ مصطفى أبو الدخيرة');
    final nam = c.sama.singleWhere((x) => x.id == 'nam-ya-fami-alfadil');
    expect(nam.kind, 'madih');
    expect(nam.speaker, 'الفاضل الحبر والمجموعة');
    final dhikr = c.sama.singleWhere((x) => x.id == 'dhikr-khalwati-01');
    expect(dhikr.kind, 'khalwati');
    expect(dhikr.speaker, 'مسيد البروفيسور الشيخ الفاتح الحبر');
    for (final x in [...c.sama, ...c.lessons]) {
      if (!x.url.contains('/content/audio/')) continue;
      final f = File('content/audio/${AudioFiles.nameOf(x)}');
      expect(x.sizeMb, (f.lengthSync() / 1e6).round(), reason: x.title);
    }
    expect(
      File('pubspec.yaml').readAsStringSync(),
      isNot(contains('content/audio')),
    );
  });

  test('the web app plays hosted clips from its own site', () {
    final c = Content.parse(File('content/content.json').readAsStringSync());
    final base = Uri.parse('https://site.example/App/#/');
    expect(
      '${c.sama.first.streamUri(web: true, base: base)}',
      'https://site.example/App/audio/burdat-albusiri-alfatih.m4a',
    );
    expect('${c.sama.first.streamUri(web: false)}', c.sama.first.url);
    expect('${item.streamUri(web: true, base: base)}', item.url);
  });
}
