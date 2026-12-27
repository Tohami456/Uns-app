import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ons/screens/mawlid.dart';

void main() {
  test('الموالد النبوية: كلها بنص مشكول', () {
    final books = MawlidBook.parse(
      File('assets/data/mawalid.json').readAsStringSync(),
    );
    expect(books.map((b) => b.id), ['barzanji', 'uthmani', 'riyad', 'samman']);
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
    final riyad = books[2].blocks;
    expect(books[2].chapters.length, 16);
    expect(riyad.where((x) => x.t == 'r').length, 15);
    // السمان: اللازمة بيتان وسطر، أربع عشرة مرة، والنسب ٣١ بيتًا.
    final samman = books[3].blocks;
    expect(samman.where((x) => x.t == 'r').length, 28);
    expect(samman.where((x) => x.t == 'rl').length, 14);
    expect(samman.where((x) => x.t == 'v').length, 31);
  });
}
