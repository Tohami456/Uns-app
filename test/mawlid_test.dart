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

  test('الموالد المصورة: صور الصفحات كلها موجودة', () {
    for (final s in mawlidScans) {
      for (var i = 1; i <= s.pages; i++) {
        expect(File(s.asset(i)).existsSync(), isTrue, reason: s.asset(i));
      }
      expect(
        Directory('assets/mawalid/${s.id}').listSync().length,
        s.pages,
        reason: s.id,
      );
    }
  });
}
