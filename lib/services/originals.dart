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
  const OriginalPdf(this.file, {required this.sizeMb, this.offset = 0});

  List<Uri> get urls => [for (final r in contentRoots) Uri.parse('${r}pdf/$file')];

  int pdfPage(int printed) => printed + offset;
  int printedPage(int pdfPage) => pdfPage - offset;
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
