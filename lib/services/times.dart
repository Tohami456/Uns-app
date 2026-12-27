import 'package:adhan/adhan.dart';
import 'package:hijri/hijri_calendar.dart';

import '../state/prefs.dart';
import 'calc_method.dart';

class City {
  final String id;
  final String name;
  final double lat;
  final double lng;

  /// رمز البلد (ISO).
  final String country;
  const City(this.id, this.name, this.lat, this.lng, this.country);

  String get countryName => _countryNames[country]!;
}

const _countryNames = {
  'SD': 'السودان',
  'EG': 'مصر',
  'SA': 'السعودية',
  'AE': 'الإمارات',
  'QA': 'قطر',
  'GB': 'بريطانيا',
};

const cities = <City>[
  City('khartoum', 'الخرطوم', 15.5007, 32.5599, 'SD'),
  City('omdurman', 'أم درمان', 15.6445, 32.4777, 'SD'),
  City('wadmadani', 'ود مدني', 14.4012, 33.5199, 'SD'),
  City('portsudan', 'بورتسودان', 19.6158, 37.2164, 'SD'),
  City('atbara', 'عطبرة', 17.7022, 33.9864, 'SD'),
  City('kassala', 'كسلا', 15.4510, 36.4000, 'SD'),
  City('elobeid', 'الأبيض', 13.1833, 30.2167, 'SD'),
  City('cairo', 'القاهرة', 30.0444, 31.2357, 'EG'),
  City('makkah', 'مكة المكرمة', 21.4225, 39.8262, 'SA'),
  City('madinah', 'المدينة المنورة', 24.4672, 39.6111, 'SA'),
  City('riyadh', 'الرياض', 24.7136, 46.6753, 'SA'),
  City('dubai', 'دبي', 25.2048, 55.2708, 'AE'),
  City('doha', 'الدوحة', 25.2854, 51.5310, 'QA'),
  City('london', 'لندن', 51.5074, -0.1278, 'GB'),
];

/// يجعل [c] موقع المستخدم.
void useCity(Prefs p, City c) {
  p.cityId = c.id;
  p.lat = c.lat;
  p.lng = c.lng;
  p.placeName = c.name;
  p.country = c.country;
  p.countryName = c.countryName;
  p.locationSet = true;
}

const prayerKeys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
const prayerNames = {
  'fajr': 'الفجر',
  'sunrise': 'الشروق',
  'dhuhr': 'الظهر',
  'asr': 'العصر',
  'maghrib': 'المغرب',
  'isha': 'العشاء',
};

/// ترتيب الأوراد في اليوم.
const slotOrder = [
  'sahar',
  'qabl_subh',
  'subh',
  'sabah',
  'ishraq',
  'duha',
  'dhuhr',
  'asr',
  'ghurub',
  'maghrib',
  'bayn',
  'isha',
  'nabi',
];

const slotHint = {
  'sahar': 'الثلث الأخير من الليل',
  'qabl_subh': 'بين سنة الصبح وفرضه',
  'subh': 'بعد صلاة الصبح',
  'sabah': 'بعد ورد الصبح وقبل الشروق',
  'ishraq': 'بعد الشروق',
  'duha': 'وقت الضحى',
  'dhuhr': 'بعد صلاة الظهر',
  'asr': 'بعد صلاة العصر',
  'ghurub': 'قبيل المغرب',
  'maghrib': 'بعد صلاة المغرب',
  'bayn': 'بين المغرب والعشاء',
  'isha': 'بعد صلاة العشاء',
  'nabi': 'بعد العشاء، إن لم تُقرأ',
};

/// أوراد تتبع صلاة مفروضة: يبدأ وقتها بدخول وقت الصلاة (الأذان)،
/// ويبقى حتى يبدأ الورد التالي. أوراد الصبح تبدأ بعد ما قبل الصبح، فلها موعدها.
const prayerOfSlot = {
  'qabl_subh': 'fajr',
  'dhuhr': 'dhuhr',
  'asr': 'asr',
  'maghrib': 'maghrib',
  'isha': 'isha',
};

/// أقل ما يبقى قبل الشروق عند بدء أوراد الصباح (بالدقائق).
const sabahBeforeSunrise = 20;

class DayTimes {
  final Map<String, DateTime> prayers;
  final Map<String, DateTime> slots;
  const DayTimes(this.prayers, this.slots);

  /// بداية وقت الورد: الأذان لأوراد الصلوات، وموعد الورد لغيرها.
  DateTime startOf(String slot) {
    final pr = prayerOfSlot[slot];
    return pr == null ? slots[slot]! : prayers[pr]!;
  }
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class TimesService {
  final Prefs prefs;
  TimesService(this.prefs);

  Coordinates get _coords => Coordinates(prefs.lat, prefs.lng);

  Map<String, DateTime> prayersFor(DateTime day) {
    final pt = PrayerTimes(
      _coords,
      DateComponents(day.year, day.month, day.day),
      calcParams(prefs, ramadan: hijriOf(day, prefs.hijriAdjust).m == 9),
    );
    return {
      'fajr': pt.fajr,
      'sunrise': pt.sunrise,
      'dhuhr': pt.dhuhr,
      'asr': pt.asr,
      'maghrib': pt.maghrib,
      'isha': pt.isha,
    };
  }

  /// مواعيد الأوراد. كل الفروق تُضبط من الإعدادات لأنها لم تُعتمد بعد.
  DayTimes forDay(DateTime day) {
    final d = dateOnly(day);
    final t = prayersFor(d);
    final y = prayersFor(d.subtract(const Duration(days: 1)));
    final o = prefs.offsets;
    Duration m(int x) => Duration(minutes: x);

    final DateTime sahar;
    if (prefs.saharMode == 'before_fajr') {
      sahar = t['fajr']!.subtract(m(o['sahar_before_fajr']!));
    } else {
      final night = t['fajr']!.difference(y['maghrib']!);
      sahar = y['maghrib']!.add(night * 2 ~/ 3);
    }
    // أوراد الصباح بعد ورد الصبح، ولا يتأخر موعدها حتى يضيق ما قبل الشروق.
    final subh = t['fajr']!.add(m(o['subh']!));
    final latest = t['sunrise']!.subtract(m(sabahBeforeSunrise));
    var sabah = t['fajr']!.add(m(o['sabah']!));
    if (sabah.isAfter(latest)) sabah = latest;
    if (!sabah.isAfter(subh)) sabah = subh.add(m(1));
    return DayTimes(t, {
      'sahar': sahar,
      'qabl_subh': t['fajr']!.add(m(o['qabl_subh']!)),
      'subh': subh,
      'sabah': sabah,
      'ishraq': t['sunrise']!.add(m(o['ishraq']!)),
      'duha': t['sunrise']!.add(m(o['duha']!)),
      'dhuhr': t['dhuhr']!.add(m(o['after_prayer']!)),
      'asr': t['asr']!.add(m(o['after_prayer']!)),
      'ghurub': t['maghrib']!.subtract(m(o['ghurub']!)),
      'maghrib': t['maghrib']!.add(m(o['after_prayer']!)),
      'bayn': t['maghrib']!.add(m(o['bayn']!)),
      'isha': t['isha']!.add(m(o['after_prayer']!)),
      'nabi': t['isha']!.add(m(o['nabi']!)),
    });
  }

  /// الورد الحالي: آخر ورد بدأ وقته (انظر [DayTimes.startOf]).
  String currentSlot(DateTime now) {
    final d = forDay(now);
    String? cur;
    for (final k in slotOrder) {
      if (!d.startOf(k).isAfter(now)) cur = k;
    }
    return cur ?? 'isha';
  }

  ({String key, DateTime time})? nextPrayer(DateTime now) {
    for (final off in [0, 1]) {
      final t = prayersFor(dateOnly(now).add(Duration(days: off)));
      for (final k in prayerKeys) {
        if (t[k]!.isAfter(now)) return (key: k, time: t[k]!);
      }
    }
    return null;
  }

  ({String slot, DateTime time}) nextSlot(DateTime now) {
    for (final off in [0, 1]) {
      final st = forDay(dateOnly(now).add(Duration(days: off))).slots;
      for (final k in slotOrder) {
        if (st[k]!.isAfter(now)) return (slot: k, time: st[k]!);
      }
    }
    return (slot: 'sahar', time: now);
  }

  double qibla() => Qibla(_coords).direction;
}

// ---------------- التقويم الهجري ----------------

const hijriMonths = [
  'مُحَرَّم',
  'صَفَر',
  'رَبِيع الأوّل',
  'رَبِيع الآخِر',
  'جُمادى الأولى',
  'جُمادى الآخِرة',
  'رَجَب',
  'شَعْبان',
  'رَمَضان',
  'شَوّال',
  'ذو القَعْدة',
  'ذو الحِجّة',
];
const gregMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];
const weekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

class HDate {
  final int d, m, y;
  const HDate(this.d, this.m, this.y);
  String get monthName => hijriMonths[m - 1];
}

HDate hijriOf(DateTime day, int adjust) {
  final h = HijriCalendar.fromDate(dateOnly(day).add(Duration(days: adjust)));
  return HDate(h.hDay, h.hMonth, h.hYear);
}

/// أيام الشهر الهجري (على أم القرى).
int hijriMonthLength(int y, int m) => HijriCalendar().getDaysInMonth(y, m);

/// اليوم الميلادي لتاريخ هجري، بتعديل الرؤية نفسه الذي يستعمله [hijriOf].
DateTime gregOfHijri(int y, int m, int d, int adjust) {
  final base = dateOnly(
    HijriCalendar().hijriToGregorian(y, m, d),
  ).subtract(Duration(days: adjust));
  for (final k in [0, -1, 1, -2, 2]) {
    final g = base.add(Duration(days: k));
    final h = hijriOf(g, adjust);
    if (h.y == y && h.m == m && h.d == d) return g;
  }
  return base;
}

/// حدود جدول أم القرى في مكتبة التقويم.
const hijriMinYear = 1357, hijriMaxYear = 1499;
final gregMin = DateTime(1938), gregMax = DateTime(2076, 12, 31);

class Occasion {
  final int m, d;
  final String name;

  /// مناسبة ليلية: تبدأ بغروب شمس اليوم الذي قبلها (مثل ليلة ٢٧ رجب).
  final bool night;
  const Occasion(this.m, this.d, this.name, {this.night = false});
}

const occasions = [
  Occasion(1, 1, 'رأس السنة الهجرية'),
  Occasion(1, 10, 'يوم عاشوراء'),
  Occasion(3, 12, 'المولد النبوي الشريف'),
  Occasion(7, 27, 'ذكرى الإسراء والمعراج', night: true),
  Occasion(8, 15, 'ليلة النصف من شعبان', night: true),
  Occasion(9, 1, 'غرة رمضان المبارك'),
  Occasion(9, 17, 'ذكرى غزوة بدر'),
  Occasion(9, 27, 'ليلة السابع والعشرين (تُلتمس ليلة القدر)', night: true),
  Occasion(10, 1, 'عيد الفطر'),
  Occasion(12, 1, 'العشر الأوائل من ذي الحجة'),
  Occasion(12, 9, 'يوم عرفة'),
  Occasion(12, 10, 'عيد الأضحى'),
];

/// موعد قادم لمناسبة سنوية.
class UpcomingOccasion {
  final Occasion occasion;
  final HDate hijri;

  /// اليوم الميلادي للمناسبة (لليلية: يوم الهجري نفسه، والليلة مساء اليوم الذي قبله).
  final DateTime day;

  /// الأيام المتبقية حتى بدء المناسبة (لليلية: حتى مساء اليوم السابق).
  final int daysLeft;
  const UpcomingOccasion(this.occasion, this.hijri, this.day, this.daysLeft);

  DateTime get startDay =>
      occasion.night ? day.subtract(const Duration(days: 1)) : day;
}

/// المناسبات السنوية القادمة بالترتيب، بدءًا من اليوم (تشمل الجارية اليوم أو الليلة).
List<UpcomingOccasion> upcomingOccasions(
  DateTime now,
  int adjust, {
  int count = 12,
}) {
  final today = dateOnly(now);
  final r = <UpcomingOccasion>[];
  for (var i = 0; i <= 400 && r.length < count; i++) {
    final d = today.add(Duration(days: i));
    final h = hijriOf(d, adjust);
    for (final o in occasions) {
      if (o.m != h.m || o.d != h.d) continue;
      // ليلة اليوم الحالي قد مضت.
      if (o.night && i == 0) continue;
      r.add(UpcomingOccasion(o, h, d, o.night ? i - 1 : i));
    }
  }
  return r;
}

/// «اليوم» / «غدًا» / «بعد يومين» / «بعد ٥ أيام» / «بعد ١٩ يومًا».
String daysLeftText(int n, String Function(Object) num, {bool night = false}) {
  if (n == 0) return night ? 'الليلة' : 'اليوم';
  if (n == 1) return night ? 'ليلة غد' : 'غدًا';
  if (n == 2) return 'بعد يومين';
  if (n <= 10) return 'بعد ${num(n)} أيام';
  return 'بعد ${num(n)} يومًا';
}

List<String> occasionsOf(HDate h) {
  final r = [
    for (final o in occasions)
      if (o.m == h.m && o.d == h.d) o.name,
  ];
  if (h.d >= 13 && h.d <= 15) r.add('من الأيام البيض');
  return r;
}
