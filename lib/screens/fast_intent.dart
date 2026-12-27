import 'package:material_ui/material_ui.dart';

import '../data/fasting.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

/// اليوم الذي تُعقد له نية الصيام الآن: غدًا بعد العشاء، واليوم قبله.
DateTime fastDayAt(AppState app, DateTime now) =>
    now.isBefore(app.times.forDay(now).prayers['isha']!)
    ? dateOnly(now)
    : DateTime(now.year, now.month, now.day + 1);

/// صفحة التذكير بالصيام المستحب: اسمه ويومه وحديث في فضله، ثم «نويتُ» أو «ليس هذه المرة».
class FastIntentScreen extends StatelessWidget {
  final DateTime day;
  const FastIntentScreen({super.key, required this.day});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final adjust = app.prefs.hijriAdjust;
    final h = hijriOf(day, adjust);
    final (text, source) = fastHadith(day, adjust);
    final fs = fontSteps[app.prefs.fontStep.clamp(0, 4)];
    final chosen = app.fastIntent(day);

    void choose(bool yes) {
      app.setFastIntent(day, yes);
      final m = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      if (!yes) return;
      m
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text('أعانك الله وتقبّل صيامك')),
        );
    }

    const pad = EdgeInsets.symmetric(horizontal: 22, vertical: 14);
    return Scaffold(
      appBar: AppBar(title: const Text('التذكير بالصيام')),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          MediaQuery.viewPaddingOf(context).bottom + 32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ArchHeader(
              title: sunnahFast(day, adjust) ?? 'صيام مستحب',
              under:
                  '${weekdays[day.weekday - 1]} ${app.num(h.d)} ${h.monthName} ${app.num(h.y)}هـ',
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                child: Column(
                  children: [
                    Text(
                      text,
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
                      source,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.gold, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              key: const Key('fast-yes'),
              style: FilledButton.styleFrom(
                backgroundColor: c.green,
                foregroundColor: Colors.white,
                padding: pad,
              ),
              onPressed: () => choose(true),
              icon: Icon(chosen == true ? Icons.check_circle : Icons.check),
              label: const Text('نويتُ الصيام'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('fast-no'),
              style: OutlinedButton.styleFrom(padding: pad),
              onPressed: () => choose(false),
              child: const Text('ليس هذه المرة'),
            ),
            const SizedBox(height: 16),
            Text(
              'النية محلها القلب، وهذا الزر تذكير بها.',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }
}
