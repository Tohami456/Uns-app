import 'package:material_ui/material_ui.dart';

import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import 'more.dart';

/// «ليلة ٢٧ رجب» أو «١٢ ربيع الأول».
String occasionDateLabel(AppState app, UpcomingOccasion u) =>
    '${u.occasion.night ? 'ليلة ' : ''}${app.num(u.hijri.d)} ${u.hijri.monthName}';

String _greg(AppState app, UpcomingOccasion u) {
  final d = u.startDay;
  return '${u.occasion.night ? 'مساء ' : ''}${weekdays[d.weekday - 1]} '
      '${app.num(d.day)} ${gregMonths[d.month - 1]} ${app.num(d.year)}';
}

/// شارة المناسبة القادمة في رأس الصفحة الرئيسية؛ بالنقر تفتح قائمة المناسبات.
class NextOccasionChip extends StatelessWidget {
  final DateTime now;
  const NextOccasionChip({super.key, required this.now});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final list = upcomingOccasions(now, app.prefs.hijriAdjust, count: 1);
    if (list.isEmpty) return const SizedBox.shrink();
    final u = list.first;
    final when = daysLeftText(u.daysLeft, app.num, night: u.occasion.night);
    return HeaderChip(
      name: u.occasion.name,
      detail: occasionDateLabel(app, u),
      badge: when,
      onTap: () => push(context, const OccasionsScreen()),
    );
  }
}

/// شريط في ترويسة الرئيسية: نجمة واسم وتفصيله وشارة ذهبية بموعده.
/// للمناسبة القادمة وللأوراد الإضافية بتنسيق واحد.
class HeaderChip extends StatelessWidget {
  final String name, detail, badge;
  final VoidCallback onTap;
  const HeaderChip({
    super.key,
    required this.name,
    this.detail = '',
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: Colors.white.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
          child: Row(
            children: [
              StarMark(size: 18, color: c.lite),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (detail.isNotEmpty)
                        TextSpan(
                          text: ' · $detail',
                          style: const TextStyle(color: Color(0xFFE4F3EB)),
                        ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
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
                  badge,
                  style: const TextStyle(
                    color: Color(0xFF3A2200),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(Icons.chevron_left, color: c.lite, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// المناسبات الدينية والذكريات السنوية القادمة بالتتالي.
class OccasionsScreen extends StatelessWidget {
  const OccasionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final list = upcomingOccasions(
      DateTime.now(),
      app.prefs.hijriAdjust,
      count: occasions.length,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('المناسبات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (i, u) in list.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                color: i == 0 ? c.goldSoft : null,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 58,
                        child: Column(
                          children: [
                            Text(
                              app.num(u.hijri.d),
                              style: TextStyle(
                                color: c.gold,
                                fontFamily: fText,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                              ),
                            ),
                            Text(
                              u.hijri.monthName,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: c.gold, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u.occasion.name,
                              style: const TextStyle(
                                fontFamily: fDisplay,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${occasionDateLabel(app, u)} ${app.num(u.hijri.y)}هـ · ${_greg(app, u)}',
                              style: TextStyle(color: c.muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        daysLeftText(
                          u.daysLeft,
                          app.num,
                          night: u.occasion.night,
                        ),
                        style: TextStyle(
                          color: c.greenText,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'المواعيد على تقويم أم القرى، ويمكن تعديله يومًا أو يومين من الإعدادات بحسب رؤية بلدك. '
              'المناسبة الليلية تبدأ بمغرب اليوم الذي قبلها.',
              style: TextStyle(color: c.muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
