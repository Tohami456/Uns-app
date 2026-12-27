import 'package:material_ui/material_ui.dart';

import '../ui/theme.dart';
import '../widgets/done_button.dart';

/// مولد معروض صورًا كصفحات طبعته، يُقلَّب بالسحب ويُكبَّر بالقرص.
class MawlidScan {
  final String id, title, subtitle;
  final int pages;
  const MawlidScan({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.pages,
  });

  /// مسار صورة الصفحة، والترقيم من ١.
  String asset(int page) =>
      'assets/mawalid/$id/${page.toString().padLeft(2, '0')}.jpg';
}

/// مولد السمان: صور الطبعة (١٣٢٦هـ) كما هي، لأن نصها غير مشكول.
const sammanScan = MawlidScan(
  id: 'samman',
  title: 'مولد السمان',
  subtitle: 'الشيخ محمد بن عبد الكريم السمان · نسخة مصورة',
  pages: 16,
);

const mawlidScans = [sammanScan];

class MawlidScanReader extends StatefulWidget {
  final MawlidScan scan;
  const MawlidScanReader(this.scan, {super.key});
  @override
  State<MawlidScanReader> createState() => _MawlidScanReaderState();
}

class _MawlidScanReaderState extends State<MawlidScanReader> {
  final _ctl = PageController();
  late final _due = mawlidDue(widget.scan.id);
  int page = 0;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final scan = widget.scan;
    return Scaffold(
      appBar: AppBar(
        title: Text(scan.title),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
              child: Text(
                '${page + 1} / ${scan.pages}',
                key: const Key('scan-page'),
              ),
            ),
          ),
        ],
      ),
      backgroundColor: c.bg,
      // زر الإتمام تحت آخر صفحة.
      bottomNavigationBar: _due != null && page == scan.pages - 1
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(heightFactor: 1, child: MawlidDone(_due)),
              ),
            )
          : null,
      body: PageView.builder(
        key: const Key('scan-pages'),
        controller: _ctl,
        itemCount: scan.pages,
        onPageChanged: (i) => setState(() => page = i),
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: Center(
            child: Image.asset(
              scan.asset(i + 1),
              fit: BoxFit.contain,
              width: double.infinity,
              semanticLabel: 'صفحة ${i + 1} من ${scan.title}',
            ),
          ),
        ),
      ),
    );
  }
}
