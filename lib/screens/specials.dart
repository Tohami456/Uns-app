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

/// شريط الأوراد الإضافية بين دوائر الأوراد وخط الإنجاز، في وقتها فقط.
/// إن اجتمع وردان تجاورا فلا يحجب أحدهما الآخر.
class SpecialBar extends StatelessWidget {
  final List<SpecialNow> specials;
  const SpecialBar(this.specials, {super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < specials.length; i += 2)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              for (final (j, s) in specials.skip(i).take(2).indexed) ...[
                if (j > 0) const SizedBox(width: 8),
                Expanded(
                  child: _SpecialChip(s, wide: i + 1 == specials.length),
                ),
              ],
            ],
          ),
        ),
    ],
  );
}

class _SpecialChip extends StatelessWidget {
  final SpecialNow special;

  /// وحده في سطره، فيتسع لذكر ليلته.
  final bool wide;
  const _SpecialChip(this.special, {required this.wide});

  static const _ink = Color(0xFF3A2200);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = special;
    final fast = s.kind == SpecialKind.fast;
    final radius = BorderRadius.circular(14);
    return Material(
      key: Key('special-${s.kind.name}'),
      color: context.c.accent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => openSpecial(context, switch (s.kind) {
          SpecialKind.mawlid => 'mawlid:${s.entry.mawlid}',
          SpecialKind.tasabih => 'tasabih',
          SpecialKind.fast => 'fast',
          SpecialKind.occasion => 'occasions',
        }),
        child: SizedBox(
          height: 44,
          child: Row(
            children: [
              // المولد لا زر إتمام في صفحته، فعلامته هنا كما في «أوراد اليوم».
              if (s.kind == SpecialKind.mawlid)
                IconButton(
                  key: const Key('special-done'),
                  tooltip: 'قرأته',
                  onPressed: () => app.toggleEntry(s.group, s.entry),
                  icon: const Icon(
                    Icons.radio_button_unchecked,
                    size: 20,
                    color: _ink,
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsetsDirectional.only(start: 12, end: 8),
                  child: StarMark(size: 16, color: _ink),
                ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text.rich(
                    TextSpan(
                      text: wide || fast ? '${s.when}: ${s.name}' : s.name,
                      children: [
                        if (wide && s.tag.isNotEmpty)
                          TextSpan(
                            text: ' · ${s.tag}',
                            style: const TextStyle(
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                      ],
                    ),
                    maxLines: 1,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (wide) const Icon(Icons.chevron_left, color: _ink, size: 20),
              const SizedBox(width: 10),
            ],
          ),
        ),
      ),
    );
  }
}
