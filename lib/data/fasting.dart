import '../services/times.dart';

/// تعديل الرؤية الذي يُحسب به التاريخ الهجري لقواعد الصيام؛ يضبطه التطبيق من الإعدادات.
int fastingAdjust = 0;

/// صيام مستحب في يوم [d] (اسمه كما يُعرض)، أو null إن لم يكن فيه.
///
/// يُستثنى رمضان (صيامه فريضة) وعيد الفطر وعيد الأضحى وأيام التشريق (١١–١٣ ذو الحجة)
/// فلا يُذكر فيها الصيام ولو وافقت اثنين أو خميسًا أو يومًا أبيض.
String? sunnahFast(DateTime d, int adjust) {
  final h = hijriOf(d, adjust);
  if (h.m == 9) return null;
  if (h.m == 10 && h.d == 1) return null;
  if (h.m == 12 && h.d >= 10 && h.d <= 13) return null;
  if (h.m == 12 && h.d == 9) return 'صيام يوم عرفة';
  if (h.m == 1) {
    if (h.d == 9) return 'صيام تاسوعاء (قبل عاشوراء)';
    if (h.d == 10) return 'صيام يوم عاشوراء';
    if (h.d == 11) return 'صيام الحادي عشر (بعد عاشوراء)';
  }
  if (h.d >= 13 && h.d <= 15) return 'صيام الأيام البيض';
  if (d.weekday == DateTime.monday) return 'صيام الاثنين';
  if (d.weekday == DateTime.thursday) return 'صيام الخميس';
  return null;
}
