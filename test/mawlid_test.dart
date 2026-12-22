import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ons/screens/mawlid.dart';
import 'package:ons/screens/mawlid_scan.dart';

void main() {
  test('الموالد النبوية: البرزنجي والعثماني ورياض الخيرات بنص مشكول', () {
    final books = MawlidBook.parse(
      File('assets/data/mawalid.json').readAsStringSync(),
    );
    expect(books.map((b) => b.id), ['barzanji', 'uthmani', 'riyad']);
    for (final b in books) {
      expect(b.blocks.length, greaterThan(50));
      final prose = b.blocks.where((x) => x.t == 'p').map((x) => x.x).join();
      // التشكيل حاضر: نسبة الحركات إلى الحروف عالية.
      final marks = RegExp('[ً-ْ]').allMatches(prose).length;
      final letters = RegExp('[ء-ي]').allMatches(prose).length;
      expect(marks / letters, greaterThan(.6));
    }
    expect(books[1].chapters.length, greaterThan(10));
    // رياض الخيرات: ١٦ فصلًا، واللازمة بعد كل فصل إلا قصيدة القيام.
    final riyad = books.last.blocks;
    expect(books.last.chapters.length, 16);
    expect(riyad.where((x) => x.t == 'r').length, 15);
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
