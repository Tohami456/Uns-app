import 'package:material_ui/material_ui.dart';

import '../ui/theme.dart';

/// سند الطريقة السمانية الإمامية القريبية: صورة يُكبَّر عليها بالأصابع.
class SanadScreen extends StatefulWidget {
  const SanadScreen({super.key});
  @override
  State<SanadScreen> createState() => _SanadScreenState();
}

class _SanadScreenState extends State<SanadScreen> {
  final _zoom = TransformationController();
  TapDownDetails? _last;

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  /// ضغطتان: تكبير على موضع الضغط، أو رجوع إلى الحجم الكامل.
  void _toggle(TapDownDetails d) {
    if (_zoom.value.getMaxScaleOnAxis() > 1.01) {
      _zoom.value = Matrix4.identity();
    } else {
      const k = 3.0;
      final p = d.localPosition;
      _zoom.value = Matrix4.identity()
        ..translateByDouble(-p.dx * (k - 1), -p.dy * (k - 1), 0, 1)
        ..scaleByDouble(k, k, 1, 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      appBar: AppBar(title: const Text('سند الطريقة')),
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onDoubleTapDown: (d) => _last = d,
              onDoubleTap: () {
                if (_last != null) _toggle(_last!);
              },
              child: InteractiveViewer(
                transformationController: _zoom,
                minScale: 1,
                maxScale: 8,
                child: Center(
                  child: Image.asset(
                    'assets/images/sanad.jpg',
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Text(
              'قرّب بإصبعين أو اضغط ضغطتين لتكبير موضع من السند.',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
