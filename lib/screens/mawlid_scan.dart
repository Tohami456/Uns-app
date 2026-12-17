import 'package:material_ui/material_ui.dart';

import '../ui/theme.dart';

/// عدد صفحات الطبعة المصورة لمولد السمان في assets/mawalid/samman.
const sammanPages = 16;

/// مولد الشيخ محمد بن عبد الكريم السمان: صور صفحات الطبعة (١٣٢٦هـ) كما هي،
/// لأن نصه غير مشكول ولم يُنقل نصًّا بعد؛ يُقلَّب بالسحب ويُكبَّر بالقرص.
class SammanScanReader extends StatefulWidget {
  const SammanScanReader({super.key});
  @override
  State<SammanScanReader> createState() => _SammanScanReaderState();
}

class _SammanScanReaderState extends State<SammanScanReader> {
  final _ctl = PageController();
  int page = 0;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      appBar: AppBar(
        title: const Text('مولد السمان'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
              child: Text(
                '${page + 1} / $sammanPages',
                key: const Key('samman-page'),
              ),
            ),
          ),
        ],
      ),
      backgroundColor: c.bg,
      body: PageView.builder(
        key: const Key('samman-pages'),
        controller: _ctl,
        itemCount: sammanPages,
        onPageChanged: (i) => setState(() => page = i),
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: Center(
            child: Image.asset(
              'assets/mawalid/samman/${(i + 1).toString().padLeft(2, '0')}.jpg',
              fit: BoxFit.contain,
              width: double.infinity,
              semanticLabel: 'صفحة ${i + 1} من مولد السمان',
            ),
          ),
        ),
      ),
    );
  }
}
