import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/day_cycle.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

/// زر «أتممتُ هذا الورد» لما لا نص له في كتاب الأوراد (المولد، محاسبة النفس).
class DoneButton extends StatelessWidget {
  final bool done;
  final VoidCallback onDone;
  const DoneButton({super.key, required this.done, required this.onDone});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: done ? c.surface2 : c.green,
        foregroundColor: done ? c.ink : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      ),
      // الضغط بعد الإتمام لا يرفع العلامة؛ ترفعها دائرتها في الرئيسية.
      onPressed: () {
        if (!done) onDone();
      },
      icon: const Icon(Icons.check),
      label: Text(done ? 'تمّ هذا الورد اليوم' : 'أتممتُ هذا الورد'),
    );
  }
}

/// المولد [id] إن كان من أوراد يوم فتحه: مجموعته وبنده واليوم الذي يُحسب له،
/// ولو امتدت قراءته إلى ما بعد منتصف الليل. وفي غير ليلته null فلا زر له.
({CycleWird group, CycleEntry entry, DateTime day})? mawlidDue(String id) {
  final day = DateTime.now();
  for (final w in dayCycle) {
    for (final e in w.entriesOn(day)) {
      if (e.mawlid == id) return (group: w, entry: e, day: day);
    }
  }
  return null;
}

/// زر الإتمام في آخر المولد ليلته، وآخر سورة الكهف في وقتها.
class MawlidDone extends StatelessWidget {
  final ({CycleWird group, CycleEntry entry, DateTime day}) due;
  const MawlidDone(this.due, {super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return DoneButton(
      done: app.entryDone(due.group, due.entry, due.day),
      onDone: () {
        app.toggleEntry(due.group, due.entry, due.day);
        if (app.prefs.vibrate) HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text('تقبّل الله منك · ${due.entry.label}')),
          );
      },
    );
  }
}
