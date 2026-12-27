import 'dart:math' as math;

import '../data/categories.dart';
import 'app_state.dart';
import 'subha.dart';

/// بدون «وِرْدِي» تُقاس السبحة على هذا العدد في اليوم.
const subhaDefaultGoal = 100;

/// آخر [n] أيام، أقدمها أولًا وآخرها اليوم.
List<DateTime> lastDays(DateTime now, [int n = 7]) => [
  for (var i = n - 1; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
];

/// نسبة بند في يوم؛ في مجموعة الصيغ تُحسب أعلى صيغة قُرئت.
double entryPct(AppState app, WirdEntry e, String day) {
  var best = 0.0;
  for (final s in e.sections(app.book)) {
    best = math.max(best, app.pctOn(s, day));
  }
  return best;
}

double categoryPct(AppState app, WirdCategory c, String day) {
  final l = c.entries.where((e) => !e.pending && !e.optional).toList();
  if (l.isEmpty) return 0;
  return l.fold(0.0, (a, e) => a + entryPct(app, e, day)) / l.length;
}

/// السبحة: متوسط ما تحقق من كل «وِرْدِي»، وإن لم يُحدَّد فالمجموع من [subhaDefaultGoal].
double subhaPct(SubhaState s, String day) {
  final counts = s.countsOn(day);
  final goals = [
    for (var k = 0; k < subhaFormulas.length; k++)
      if (s.target(k) > 0) math.min<double>(counts[k] / s.target(k), 1),
  ];
  if (goals.isNotEmpty) return average(goals);
  final total = counts.fold<int>(0, (a, b) => a + b);
  return math.min<double>(total / subhaDefaultGoal, 1);
}

double average(Iterable<double> l) =>
    l.isEmpty ? 0 : l.reduce((a, b) => a + b) / l.length;
