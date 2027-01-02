import 'dart:convert';

/// إعدادات المستخدم. كل قيمة هنا قابلة للتعديل من شاشة الإعدادات.
class Prefs {
  String theme; // auto | light | dark
  int fontStep; // 0..4
  bool arabicDigits;
  String cityId; // معرّف مدينة، أو gps
  double lat;
  double lng;
  String placeName;

  /// هل حُدّد الموقع (تلقائيًا أو يدويًا)؟ إن لم يُحدّد سُئل المستخدم عند التشغيل.
  bool locationSet;

  /// بلد الموقع: رمزه (ISO) واسمه. فارغ إن لم يُعرف بعد.
  String country;
  String countryName;

  /// طريقة حساب المواقيت: auto (حسب البلد)، أو معرّف طريقة اختارها المستخدم.
  String method;
  bool hanafiAsr;
  int hijriAdjust; // -2..2

  /// عرض التقويم بالشهر الميلادي، والأصل الهجري.
  bool calendarGreg;
  bool autoAdvance;
  bool vibrate;

  /// تنبيه مساء الليلة السابقة ليوم صيام مستحب.
  bool fastRemind;

  /// تنبيه المولد ليلته، وصلاة التسابيح، والمناسبات السنوية (انظر specials.dart).
  bool mawlidRemind, tasabihRemind, occasionRemind, kahfRemind;

  /// sahar: last_third | before_fajr
  String saharMode;

  /// فروق مواعيد الأوراد بالدقائق (تقديرات لم تُعتمد بعد).
  Map<String, int> offsets;

  /// تنبيه كل ورد: مفعّل؟ وكم دقيقة قبل موعده.
  Map<String, ({bool on, int before})> reminders;

  /// صوت جرس كل ورد: uns (نغمة أُنْس) أو vibrate (اهتزاز فقط).
  Map<String, String> reminderSound;

  Prefs({
    this.theme = 'auto',
    this.fontStep = 2,
    this.arabicDigits = true,
    this.cityId = 'khartoum',
    this.lat = 15.5007,
    this.lng = 32.5599,
    this.placeName = 'الخرطوم',
    this.locationSet = false,
    this.country = '',
    this.countryName = '',
    this.method = 'auto',
    this.hanafiAsr = false,
    this.hijriAdjust = 0,
    this.calendarGreg = false,
    this.autoAdvance = true,
    this.vibrate = true,
    this.fastRemind = true,
    this.mawlidRemind = true,
    this.tasabihRemind = true,
    this.kahfRemind = true,
    this.occasionRemind = true,
    this.saharMode = 'before_fajr',
    Map<String, int>? offsets,
    Map<String, ({bool on, int before})>? reminders,
    Map<String, String>? reminderSound,
  }) : offsets = {...defaultOffsets, ...?offsets},
       reminders = {...defaultReminders, ...?reminders},
       reminderSound = {...?reminderSound};

  static const soundUns = 'uns';
  static const soundVibrate = 'vibrate';

  /// صوت جرس الورد، والأصل نغمة أُنْس.
  String soundOf(String slot) =>
      reminderSound[slot] == soundVibrate ? soundVibrate : soundUns;

  static const defaultOffsets = {
    'after_prayer': 10, // أوراد الظهر والعصر والمغرب والعشاء بعد الصلاة
    'qabl_subh': 5, // بعد أذان الفجر
    'subh': 20, // بعد أذان الفجر
    'sabah': 40, // بعد أذان الفجر، وقبل الشروق دائمًا
    'ishraq': 15, // بعد الشروق
    'duha': 120, // بعد الشروق
    'ghurub': 30, // قبل المغرب
    'bayn': 30, // ما بين العشائين: بعد أذان المغرب
    'nabi': 60, // تنبيه الصلاة على النبي ﷺ: بعد أذان العشاء
    'sahar_before_fajr': 120, // إذا اختير "قبل الفجر بمدة"
  };

  static const defaultReminders = <String, ({bool on, int before})>{
    'sahar': (on: true, before: 15),
    'qabl_subh': (on: false, before: 0),
    'subh': (on: true, before: 0),
    'sabah': (on: true, before: 0),
    'ishraq': (on: true, before: 0),
    'duha': (on: false, before: 0),
    'dhuhr': (on: true, before: 0),
    'asr': (on: true, before: 0),
    'ghurub': (on: true, before: 10),
    'maghrib': (on: true, before: 0),
    'bayn': (on: true, before: 0),
    'isha': (on: true, before: 0),
    'nabi': (on: true, before: 0),
  };

  static const version = 3;

  Map<String, dynamic> toJson() => {
    'v': version,
    'theme': theme,
    'fontStep': fontStep,
    'arabicDigits': arabicDigits,
    'cityId': cityId,
    'lat': lat,
    'lng': lng,
    'placeName': placeName,
    'locationSet': locationSet,
    'country': country,
    'countryName': countryName,
    'method': method,
    'hanafiAsr': hanafiAsr,
    'hijriAdjust': hijriAdjust,
    'calendarGreg': calendarGreg,
    'autoAdvance': autoAdvance,
    'vibrate': vibrate,
    'fastRemind': fastRemind,
    'mawlidRemind': mawlidRemind,
    'tasabihRemind': tasabihRemind,
    'kahfRemind': kahfRemind,
    'occasionRemind': occasionRemind,
    'saharMode': saharMode,
    'offsets': offsets,
    'reminders': {
      for (final e in reminders.entries)
        e.key: {'on': e.value.on, 'before': e.value.before},
    },
    'reminderSound': reminderSound,
  };

  factory Prefs.fromJson(Map<String, dynamic> j) {
    final rem = <String, ({bool on, int before})>{};
    (j['reminders'] as Map?)?.forEach((k, v) {
      rem[k as String] = (
        on: v['on'] == true,
        before: (v['before'] as num?)?.toInt() ?? 0,
      );
    });
    final v = (j['v'] as num?) ?? 1;
    final method = j['method'] as String? ?? 'auto';
    return Prefs(
      theme: j['theme'] as String? ?? 'auto',
      fontStep: (j['fontStep'] as num?)?.toInt() ?? 2,
      // الإصدار ٢ جعل الأرقام العربية هي الأصل، فلا نعتدّ بالقيمة المحفوظة قبله.
      arabicDigits:
          v < 2 || j['arabicDigits'] == true,
      cityId: j['cityId'] as String? ?? 'khartoum',
      lat: (j['lat'] as num?)?.toDouble() ?? 15.5007,
      lng: (j['lng'] as num?)?.toDouble() ?? 32.5599,
      placeName: j['placeName'] as String? ?? 'الخرطوم',
      // من غيّر المدينة قبل هذا الإصدار فقد حدّد موقعه.
      locationSet:
          j['locationSet'] == true ||
          (j['locationSet'] == null &&
              j['cityId'] != null &&
              j['cityId'] != 'khartoum'),
      country: j['country'] as String? ?? '',
      countryName: j['countryName'] as String? ?? '',
      // قبل الإصدار ٣ كانت المصرية هي الأصل لا اختيارًا، فتصير تلقائية.
      method: v < 3 && method == 'egyptian' ? 'auto' : method,
      hanafiAsr: j['hanafiAsr'] == true,
      hijriAdjust: (j['hijriAdjust'] as num?)?.toInt() ?? 0,
      calendarGreg: j['calendarGreg'] == true,
      autoAdvance: j['autoAdvance'] != false,
      vibrate: j['vibrate'] != false,
      fastRemind: j['fastRemind'] != false,
      mawlidRemind: j['mawlidRemind'] != false,
      tasabihRemind: j['tasabihRemind'] != false,
      kahfRemind: j['kahfRemind'] != false,
      occasionRemind: j['occasionRemind'] != false,
      saharMode: j['saharMode'] as String? ?? 'before_fajr',
      offsets: (j['offsets'] as Map?)?.map(
        (k, v) => MapEntry(k as String, (v as num).toInt()),
      ),
      reminders: rem,
      reminderSound: (j['reminderSound'] as Map?)?.map(
        (k, v) => MapEntry(k as String, '$v'),
      ),
    );
  }

  String encode() => jsonEncode(toJson());
  static Prefs decode(String? s) {
    if (s == null) return Prefs();
    try {
      return Prefs.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return Prefs();
    }
  }
}
