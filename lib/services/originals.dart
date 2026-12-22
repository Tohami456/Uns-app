import 'dart:async';

import 'package:http/http.dart' as http;

import '../data/content.dart';
import 'originals_stub.dart' if (dart.library.io) 'originals_io.dart';

// «الأصل المطبوع»: نسخة PDF من الكتاب، لا تُضمَّن في التطبيق، بل تُحمَّل
// عند أول طلب من مجلد content/pdf في المستودع وتُحفظ على الجهاز.

/// ملف الأصل في المستودع، وحجمه التقريبي للعرض قبل التحميل.
class OriginalPdf {
  final String file;
  final int sizeMb;
  /// رقم صفحة الـPDF = رقم الصفحة المطبوعة + offset.
  final int offset;
  /// فروق إضافية تبدأ من صفحة مطبوعة معيّنة (حين تنقص النسخة المصوّرة صفحة):
  /// {الصفحة المطبوعة: الفرق من عندها فصاعدًا}.
  final Map<int, int> offsetsFrom;
  /// الجزء الذي يخصّه هذا الملف في ديوان متعدد الأجزاء (يطابق Poem.letter).
  final String? part;
  const OriginalPdf(
    this.file, {
    required this.sizeMb,
    this.offset = 0,
    this.offsetsFrom = const {},
    this.part,
  });

  List<Uri> get urls => [for (final r in contentRoots.reversed) Uri.parse('${r}pdf/$file')];

  int _offsetAt(int printed) {
    var o = offset;
    for (final e in offsetsFrom.entries) {
      if (printed >= e.key) o = e.value;
    }
    return o;
  }

  int pdfPage(int printed) => printed + _offsetAt(printed);

  int printedPage(int pdfPage) {
    // أكبر صفحة مطبوعة تقع على صفحة الـPDF هذه أو قبلها.
    var best = pdfPage - offset;
    for (final e in offsetsFrom.entries) {
      final p = pdfPage - e.value;
      if (p >= e.key) best = p;
    }
    return best;
  }
}

abstract class OriginalStore {
  /// مسار النسخة المحفوظة، أو null إن لم تُحمَّل بعد (وعلى الويب دائمًا).
  Future<String?> path(OriginalPdf pdf);
  Future<void> delete(OriginalPdf pdf);

  /// يُحمِّل الملف ويحفظه، ويُبلغ بنسبة التقدّم (0..1)؛ يُرجع المسار.
  Future<String> download(OriginalPdf pdf, void Function(double) onProgress);

  /// على الويب لا يُحفظ شيء: يُعرض الملف من رابطه مباشرة.
  bool get canSave;
}

final OriginalStore originals = platformOriginalStore();

/// يفتح اتصالًا بأول رابط يعمل من روابط المحتوى.
Future<http.StreamedResponse> openOriginal(http.Client client, OriginalPdf pdf) async {
  Object? err;
  for (final u in pdf.urls) {
    try {
      final r = await client.send(http.Request('GET', u)).timeout(const Duration(seconds: 20));
      if (r.statusCode == 200) return r;
      err = 'HTTP ${r.statusCode}';
    } catch (e) {
      err = e;
    }
  }
  throw Exception('تعذّر تحميل الأصل: $err');
}
