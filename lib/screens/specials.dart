import 'package:material_ui/material_ui.dart';

import '../data/day_cycle.dart';
import '../data/specials.dart';
import '../state/app_state.dart';
import 'fast_intent.dart';
import 'mawlid.dart';
import 'more.dart';
import 'occasions.dart';
import 'quran.dart';
import 'reader.dart';

/// يفتح ما يخص ورد إضافي بحسب [payload] تنبيهه؛ false إن لم يكن منها.
bool openSpecial(BuildContext context, String payload) {
  if (payload.startsWith('mawlid:')) {
    openMawlid(context, payload.substring('mawlid:'.length));
  } else if (payload == 'kahf') {
    openSurah(context, 18);
  } else if (payload == 'fast') {
    final app = AppScope.read(context);
    push(context, FastIntentScreen(day: fastDayAt(app, DateTime.now())));
  } else if (payload == 'occasions') {
    push(context, const OccasionsScreen());
  } else if (payload == 'tasabih') {
    final app = AppScope.read(context);
    for (final w in dayCycle) {
      for (final e in w.entries) {
        if (e.when?.untilDone != true) continue;
        final s = w.entrySections(app.book, e).firstOrNull;
        if (s != null) openReader(context, s, group: w);
      }
    }
  } else {
    return false;
  }
  return true;
}

/// شريط الأوراد الإضافية بين دوائر الأوراد وخط الإنجاز، في وقتها فقط،
/// بتنسيق شريط المناسبة القادمة. ولكل ورد سطره إن اجتمع أكثر من ورد.
class SpecialBar extends StatelessWidget {
  final List<SpecialNow> specials;
  const SpecialBar(this.specials, {super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final s in specials)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: HeaderChip(
            key: Key('special-${s.kind.name}'),
            name: s.name,
            detail: s.tag,
            badge: s.when,
            onTap: () => openSpecial(context, switch (s.kind) {
              SpecialKind.mawlid => 'mawlid:${s.entry.mawlid}',
              SpecialKind.kahf => 'kahf',
              SpecialKind.tasabih => 'tasabih',
              SpecialKind.fast => 'fast',
              SpecialKind.occasion => 'occasions',
            }),
          ),
        ),
    ],
  );
}
