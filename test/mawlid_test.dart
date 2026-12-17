import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ons/screens/mawlid.dart';
import 'package:ons/screens/mawlid_scan.dart';

void main() {
  test('كتب المولد: البرزنجي والعثماني بنص مشكول', () {
    final books = MawlidBook.parse(
      File('assets/data/mawalid.json').readAsStringSync(),
    );
    expect(books.map((b) => b.id), ['barzanji', 'uthmani']);
    for (final b in books) {
      expect(b.blocks.length, greaterThan(50));
      final prose = b.blocks.where((x) => x.t == 'p').map((x) => x.x).join();
      // التشكيل حاضر: نسبة الحركات إلى الحروف عالية.
      final marks = RegExp('[ً-ْ]').allMatches(prose).length;
      final letters = RegExp('[ء-ي]').allMatches(prose).length;
      expect(marks / letters, greaterThan(.6));
    }
    expect(books.last.chapters.length, greaterThan(10));
  });

  test('مولد السمان: صور الصفحات كلها موجودة', () {
    for (var i = 1; i <= sammanPages; i++) {
      final f = File(
        'assets/mawalid/samman/${i.toString().padLeft(2, '0')}.jpg',
      );
      expect(f.existsSync(), isTrue, reason: '$i');
    }
    expect(Directory('assets/mawalid/samman').listSync().length, sammanPages);
  });
}
