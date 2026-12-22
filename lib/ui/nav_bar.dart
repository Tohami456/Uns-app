import 'package:material_ui/material_ui.dart';

import 'line_icon.dart';
import 'theme.dart';

/// شريط التنقل: خمسة أبواب، والسبحة ذهبية بارزة في الوسط.
class OnsNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const OnsNavBar({super.key, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final items = [
      (Ic.home, 'الرئيسية'),
      (Ic.awrad, 'الأوراد'),
      (Ic.subha, 'السبحة'),
      (Ic.quran, 'المصحف'),
      (Ic.settings, 'الإعدادات'),
    ];

    Widget item(int i) {
      final on = index == i;
      final color = on ? c.greenText : c.muted;
      final center = i == 2;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: InkResponse(
            key: Key('nav-$i'),
            onTap: () => onTap(i),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (center)
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: c.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.surface, width: 4),
                    ),
                    alignment: Alignment.center,
                    child: LineIcon(
                      items[i].$1,
                      size: 28,
                      color: const Color(0xFF3A2200),
                    ),
                  )
                else
                  LineIcon(items[i].$1, color: color),
                const SizedBox(height: 2),
                Text(
                  items[i].$2,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: color,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),
      );
    }

    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: c.line),
      ),
      child: SafeArea(
        top: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: SizedBox(
            height: 80,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (var i = 0; i < items.length; i++) item(i)],
            ),
          ),
        ),
      ),
    );
  }
}
