import 'package:material_ui/material_ui.dart';

import '../ui/line_icon.dart';
import '../ui/theme.dart';

class QuranScreen extends StatelessWidget {
  const QuranScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      children: [
        const GreenHeader(title: 'القرآن الكريم', subtitle: 'قيد الإعداد'),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  LineIcon(Ic.quran, size: 88, color: c.greenText),
                  const SizedBox(height: 18),
                  Text(
                    'يُضاف المصحف الشريف وتلاواته من مصدر معتمد في تحديث قادم.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: c.muted, fontSize: 16, height: 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
