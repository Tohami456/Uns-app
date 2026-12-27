import 'package:material_ui/material_ui.dart';

import '../data/day_cycle.dart';
import '../data/specials.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import 'calendar.dart';
import 'mawlid.dart';
import 'more.dart';
import 'occasions.dart';
import 'reader.dart';

/// يفتح ما يخص ورد إضافي بحسب [payload] تنبيهه؛ false إن لم يكن منها.
bool openSpecial(BuildContext context, String payload) {
  if (payload.startsWith('mawlid:')) {
    openMawlid(context, payload.substring('mawlid:'.length));
  } else if (payload == 'fast') {
    push(context, const BarePage('التقويم', CalendarScreen()));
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

/// شريط الورد الإضافي مكان شارة المناسبة متى حان وقته.
class SpecialChip extends StatelessWidget {
  final SpecialNow special;
  const SpecialChip(this.special, {super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final s = special;
    final mawlid = s.kind == SpecialKind.mawlid;
    final radius = BorderRadius.circular(14);
    return Material(
      key: const Key('special-chip'),
      color: c.accent.withValues(alpha: .2),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: c.accent.withValues(alpha: .75)),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: () => openSpecial(context, switch (s.kind) {
          SpecialKind.mawlid => 'mawlid:${s.entry.mawlid}',
          SpecialKind.tasabih => 'tasabih',
          SpecialKind.fast => 'fast',
          SpecialKind.occasion => 'occasions',
        }),
        child: Row(
          children: [
            // المولد لا زر إتمام في صفحته، فعلامته هنا كما في «أوراد اليوم».
            if (mawlid)
              IconButton(
                key: const Key('special-done'),
                tooltip: 'قرأته',
                visualDensity: VisualDensity.compact,
                onPressed: () => app.toggleEntry(s.group, s.entry),
                icon: Icon(
                  Icons.radio_button_unchecked,
                  size: 20,
                  color: c.lite,
                ),
              )
            else
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 10, end: 8),
                child: StarMark(size: 18, color: c.lite),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: s.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (s.tag.isNotEmpty)
                        TextSpan(
                          text: ' · ${s.tag}',
                          style: const TextStyle(color: Color(0xFFE4F3EB)),
                        ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: c.accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                s.when,
                style: const TextStyle(
                  color: Color(0xFF3A2200),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.chevron_left, color: c.lite, size: 20),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}
