import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/day_cycle.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

/// صفحة بند يُختم به ورد المجموعة ولا نص له في كتاب الأوراد (محاسبة النفس):
/// كلمة الشيخ فيه، وزر الإتمام في أسفلها.
class ClosingEntryScreen extends StatelessWidget {
  final CycleWird group;
  final CycleEntry entry;
  const ClosingEntryScreen({
    super.key,
    required this.group,
    required this.entry,
  });

  void _finish(BuildContext context, AppState app) {
    app.toggleEntry(group, entry);
    if (app.prefs.vibrate) HapticFeedback.heavyImpact();
    final stat = app.groupStat(group);
    // المجموعة قد يبقى منها ورد سابق لم يُقرأ، فلا يُقال إنها اكتملت.
    final name = stat.done >= stat.total ? group.title : entry.label;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text('اكتملت $name، تقبّل الله منك')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final done = app.entryDone(group, entry);
    final fs = fontSteps[app.prefs.fontStep.clamp(0, 4)];
    final quote = entry.quote;
    final verse = entry.verse;
    return Scaffold(
      appBar: AppBar(
        title: Text(entry.label, style: TextStyle(fontSize: 17, color: c.lite)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Center(
              child: Text(
                '${app.num(done ? 100 : 0)}٪',
                style: TextStyle(color: c.lite, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          // يسع رسالة الإتمام فلا تغطي الزر.
          MediaQuery.viewPaddingOf(context).bottom + 96,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ArchHeader(title: entry.label, under: 'ختام ${group.title}'),
            if (quote != null) ...[
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                  child: Column(
                    children: [
                      Text(
                        quote.$1,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: fText,
                          fontSize: fs,
                          height: 2,
                          color: c.reading,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        quote.$2,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.gold, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (verse != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, half) in [verse.$1, verse.$2].indexed)
                        Text(
                          half,
                          // الصدر من أول السطر والعجز من آخره، كما في الدواوين.
                          textAlign: i == 0 ? TextAlign.start : TextAlign.end,
                          style: TextStyle(
                            fontFamily: fText,
                            fontSize: fs * .95,
                            height: 2,
                            color: c.reading,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        verse.$3,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.gold, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 28),
            Center(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: done ? c.surface2 : c.green,
                  foregroundColor: done ? c.ink : Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                ),
                // الضغط بعد الإتمام لا يرفع العلامة؛ ترفعها دائرتها في الرئيسية.
                onPressed: () {
                  if (!done) _finish(context, app);
                },
                icon: const Icon(Icons.check),
                label: Text(done ? 'تمّ هذا الورد اليوم' : 'أتممتُ هذا الورد'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
