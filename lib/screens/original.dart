import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../services/originals.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

/// زر هادئ «عرض الأصل المطبوع» يفتح الـPDF على الصفحة المطبوعة [page].
class OriginalButton extends StatelessWidget {
  final OriginalPdf pdf;
  final String title;
  final int? page;
  /// نص الزر بدل «عرض الأصل المطبوع» (مثل اسم الجزء).
  final String? label;
  const OriginalButton({super.key, required this.pdf, required this.title, this.page, this.label});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final app = AppScope.of(context);
    return Align(
      child: TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: c.greenText),
        icon: const Icon(Icons.menu_book_outlined, size: 18),
        label: Text(
          page == null
              ? (label ?? 'عرض الأصل المطبوع')
              : 'عرض الأصل المطبوع${pdf.part == null ? '' : '، ${pdf.part}'}، ص ${app.num(page!)}',
          style: const TextStyle(fontSize: 13.5),
        ),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => OriginalScreen(pdf: pdf, title: title, page: page),
          ),
        ),
      ),
    );
  }
}

/// عارض الأصل: يطلب الإذن بالتحميل أول مرة، ثم يعرض النسخة المحفوظة.
class OriginalScreen extends StatefulWidget {
  final OriginalPdf pdf;
  final String title;
  /// الصفحة المطبوعة المطلوبة؛ null = أول الكتاب.
  final int? page;
  const OriginalScreen({super.key, required this.pdf, required this.title, this.page});

  @override
  State<OriginalScreen> createState() => _OriginalScreenState();
}

class _OriginalScreenState extends State<OriginalScreen> {
  String? _path;
  bool _checking = true, _loading = false;
  double _progress = 0;
  String? _error;
  int? _shown; // الصفحة المطبوعة الظاهرة الآن

  @override
  void initState() {
    super.initState();
    _shown = widget.page;
    originals.path(widget.pdf).then((p) {
      if (mounted) setState(() => (_path = p, _checking = false));
    });
  }

  Future<void> _download() async {
    setState(() => (_loading = true, _error = null, _progress = 0));
    try {
      final p = await originals.download(widget.pdf, (v) {
        if (mounted) setState(() => _progress = v);
      });
      if (mounted) setState(() => (_path = p, _loading = false));
    } catch (_) {
      if (mounted) {
        setState(() => (
          _loading = false,
          _error = 'تعذّر التحميل. تأكد من الاتصال بالإنترنت ثم أعد المحاولة.',
        ));
      }
    }
  }

  Future<void> _delete() async {
    await originals.delete(widget.pdf);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final app = AppScope.of(context);
    final web = !originals.canSave;
    final ready = web || _path != null;
    return Scaffold(
      backgroundColor: ready ? const Color(0xFF5B5446) : null,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.title}: ${widget.pdf.part ?? 'الأصل المطبوع'}'),
            if (ready && _shown != null && _shown! > 0)
              Text(
                'ص ${app.num(_shown!)}',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400),
              ),
          ],
        ),
        actions: [
          if (_path != null)
            PopupMenuButton<int>(
              onSelected: (_) => _delete(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 0, child: Text('حذف النسخة المحفوظة من الجهاز')),
              ],
            ),
        ],
      ),
      body: _checking
          ? const Center(child: CircularProgressIndicator())
          : ready
          ? _viewer(web)
          : _offer(c, app),
    );
  }

  Widget _viewer(bool web) {
    final start = widget.page == null ? 1 : widget.pdf.pdfPage(widget.page!);
    final params = PdfViewerParams(
      backgroundColor: const Color(0xFF5B5446),
      onPageChanged: (n) {
        if (n != null && mounted) {
          setState(() => _shown = widget.pdf.printedPage(n));
        }
      },
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: web
          ? PdfViewer.uri(widget.pdf.urls.first, initialPageNumber: start, params: params)
          : PdfViewer.file(_path!, initialPageNumber: start, params: params),
    );
  }

  Widget _offer(OnsColors c, AppState app) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.menu_book_outlined, size: 40, color: c.gold),
                const SizedBox(height: 12),
                Text(
                  'نسخة مصوّرة من الطبعة الأصلية للديوان',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: fTitle, fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'حجمها نحو ${app.num(widget.pdf.sizeMb)} ميغابايت، تُحمَّل مرة واحدة وتُحفظ على جهازك، ثم تفتح دون إنترنت.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.muted, height: 1.6),
                ),
                const SizedBox(height: 18),
                if (_loading) ...[
                  LinearProgressIndicator(value: _progress == 0 ? null : _progress),
                  const SizedBox(height: 8),
                  Text('${app.num((_progress * 100).round())}٪', style: TextStyle(color: c.muted)),
                ] else
                  FilledButton.icon(
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('تحميل الأصل'),
                    onPressed: _download,
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: c.danger)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
