import '../services/times.dart';
import 'fasting.dart';
import 'models.dart';

/// بند في مجموعة: ورد واحد، أو عدة أقسام تُقرأ متتابعة باسم واحد
/// (مثل راتب السعادة والصلوات الطيبية).
class CycleEntry {
  final String label;
  final List<String> ids;

  /// متى يظهر في «أوراد اليوم»؛ بلا قاعدة يظهر كل يوم.
  final When? when;

  /// كتاب مولد يُفتح مباشرة بدل أقسام الأوراد.
  final String? mawlid;

  /// سورة تُفتح كاملة من المصحف.
  final int? surah;

  /// كلمة تُعرض في صفحة بند لا نص له، وقائلها.
  final (String, String)? quote;

  /// بيت يُعرض تحتها: الصدر والعجز وقائله.
  final (String, String, String)? verse;

  /// نافلة تُعرض كل يوم ولا يُنقص تركها من اكتمال المجموعة.
  final bool optional;

  const CycleEntry(
    this.label,
    this.ids, {
    this.when,
    this.mawlid,
    this.surah,
    this.quote,
    this.verse,
    this.optional = false,
  });

  /// بند بلا نص في كتاب الأوراد (كمحاسبة النفس أو المولد): إنجازه علامة تُوضع باليد.
  bool get manual => ids.isEmpty;

  /// ورد إضافي في يومه (له قاعدة ظهور) أو نافلة: يُعلَّم ويُفتح، ولا يدخل في اكتمال المجموعة.
  bool get extra => when != null || optional;

  /// اسمه في يوم [d]: الصيام يتغير اسمه بحسب اليوم.
  String titleOn(DateTime d) =>
      when?.fast == true ? (sunnahFast(d, fastingAdjust) ?? label) : label;

  /// مفتاح حفظ إنجاز البند اليدوي.
  String get key => mawlid ?? label;

  bool on(DateTime d) => when?.on(d) ?? true;
}

/// قاعدة ظهور ورد خاص: أيام من الأسبوع (بأرقام DateTime.weekday).
/// [tag] ما يُكتب بجوار اسمه، مثل «ليلة الجمعة».
class When {
  final Set<int> weekdays;
  final String tag;

  /// أسبوعي يظهر في [weekdays]، إلا إن أُدّي قبلها في أسبوعه الذي يبدأ من هذا اليوم.
  final int? weekStart;

  /// صيام مستحب بقواعده الهجرية (انظر fasting.dart).
  final bool fast;

  const When.weekdays(this.weekdays, this.tag) : weekStart = null, fast = false;
  const When.weeklyUntilDone(this.weekStart, this.weekdays, this.tag)
    : fast = false;
  const When.fasting()
    : weekdays = const {},
      tag = '',
      weekStart = null,
      fast = true;

  bool get untilDone => weekStart != null;

  bool on(DateTime d) {
    if (fast) return sunnahFast(d, fastingAdjust) != null;
    return weekdays.contains(d.weekday);
  }

  /// أول يوم من أسبوع [d] (الأسبوع يبدأ من [weekStart]).
  DateTime weekStartOf(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    return day.subtract(Duration(days: (day.weekday - weekStart! + 7) % 7));
  }
}

/// مجموعة من أوراد اليوم والليلة كما تظهر في الترويسة وفي «أوراد اليوم».
/// [slots] أوقات الأوراد التي تشملها من جدول المواقيت، وأولها وقت المجموعة.
/// [open]: لا وقت محددًا لها، وتلي المجموعة السابقة متى اكتملت.
class CycleWird {
  final String key, label, title;
  final List<String> slots;
  final List<CycleEntry> entries;
  final bool open;
  const CycleWird(
    this.key,
    this.label,
    this.title,
    this.slots,
    this.entries, {
    this.open = false,
  });

  /// وقت المجموعة في جدول المواقيت.
  String get slot => slots.first;

  List<String> get ids => [for (final e in entries) ...e.ids];

  /// يحدد التطبيق به البنود الأسبوعية التي أُدّيت قبل اليوم في أسبوعها فتغيب عنه.
  static bool Function(CycleEntry e, DateTime day)? doneEarlier;

  /// بنود المجموعة التي تظهر في يوم [d] (اليوم إن لم يُحدد).
  List<CycleEntry> entriesOn([DateTime? d]) {
    final t = d ?? DateTime.now();
    return [
      for (final e in entries)
        if (e.on(t) &&
            !(e.when?.untilDone == true && (doneEarlier?.call(e, t) ?? false)))
          e,
    ];
  }

  /// أقسام المجموعة في يوم [d] بالترتيب. القسم المكرر في أكثر من مجموعة يُحسب إنجازه لكل مجموعة وحدها.
  List<Section> sections(AwradBook b, [DateTime? d]) => [
    for (final e in entriesOn(d))
      for (final id in e.ids) ?scopedSection(b, id, key),
  ];

  /// بند يُختم به ورد المجموعة ولا نص له (محاسبة النفس)، وله صفحة بعد آخر أقسامها.
  CycleEntry? get closing =>
      entries.where((e) => e.manual && !e.extra).lastOrNull;

  List<Section> entrySections(AwradBook b, CycleEntry e) => [
    for (final id in e.ids) ?scopedSection(b, id, key),
  ];
}

Section? scopedSection(AwradBook b, String id, String group) {
  final s = b.sections.where((x) => x.id == id).firstOrNull;
  if (s == null) return null;
  return repeatedIds.contains(id) ? s.inGroup(group) : s;
}

const _ratib = CycleEntry('راتب السعادة', [
  'ratib_saada',
  'tawassul_sammani',
  'salat_nuqta',
  'salat_nuriyya',
  'raiyya_abdelmahmoud',
  'salat_jawhara',
  'raiyya_fatih',
  'salat_azama',
  'siniyya',
  'dhikr_dua',
]);
const _musabbaat = CycleEntry('المسبعات', ['musabbaat_khadriyya']);
const _aman = CycleEntry('حزب الأمان', ['hizb_aman']);
const _mathura = CycleEntry('دعاء وصلوات مأثورة', ['dua_wa_salawat_mathura']);

/// تُختم بها أوراد الضحى والمساء، ولا نص لها.
/// والكلمة من «رسالة فريدة» في وصايا الشيخ (assets/data/wasaya.json) كما هي.
const _muhasaba = CycleEntry(
  'محاسبة النفس',
  [],
  quote: (
    'ومن ضمن أورادنا محاسبة النفس عَلَى الشهوات والزلات',
    'الشيخ قريب الله ابن أبي صالح الطيبي',
  ),
  // نصه كما في ديوان «شرب الكاس» (assets/data/diwan_sharb.json).
  verse: (
    'وَحَاسِبِ النَّفْسَ مِنْ قَبْلِ الْحِسَابِ عَسَى',
    'تَنَلْ بِذَا يَوْمَهُ عَالٍ مِنَ الْقَدَمِ',
    'الشيخ عبد المحمود نور الدائم الطيبي',
  ),
);

/// الصيام المستحب في يومه: اسمه يتغير بحسب اليوم (انظر [CycleEntry.titleOn]).
const _siyam = CycleEntry('صيام مستحب', [], when: When.fasting());

/// سورة الكهف من مغرب الخميس إلى مغرب الجمعة: بند في ليلتها وبند في يومها،
/// وعلامتهما واحدة (انظر [AppState.entryDone]).
const kahfNight = CycleEntry(
  'سورة الكهف',
  [],
  surah: 18,
  when: When.weekdays({DateTime.thursday}, 'ليلة الجمعة'),
);
const kahfDay = CycleEntry(
  'سورة الكهف',
  [],
  surah: 18,
  when: When.weekdays({DateTime.friday}, 'يوم الجمعة'),
);

/// أوراد اليوم والليلة بترتيب الترويسة، بدءًا من الظهر كما طلب المستخدم.
const dayCycle = <CycleWird>[
  CycleWird(
    'dhuhr',
    'الظهر',
    'ورد الظُّهر',
    ['dhuhr'],
    [
      CycleEntry('ورد الظهر', ['awrad_dhuhr']),
    ],
  ),
  CycleWird(
    'asr',
    'العصر',
    'ورد العَصر',
    ['asr'],
    [
      CycleEntry('ورد العصر', ['awrad_asr']),
    ],
  ),
  CycleWird(
    'masa',
    'المساء',
    'أوراد المسَاء',
    ['ghurub'],
    [
      CycleEntry('ورد الغروب', ['wird_ghurub']),
      CycleEntry('حزب النووي', ['hizb_nawawi']),
      CycleEntry('منظومة الحروف', ['manzumat_huruf']),
      _musabbaat,
      _aman,
      _muhasaba,
    ],
  ),
  CycleWird(
    'maghrib',
    'المغرب',
    'ورد المَغرب',
    ['maghrib'],
    [
      CycleEntry('ورد المغرب', ['awrad_maghrib']),
      CycleEntry('نوافل ما بعد المغرب', ['nawafil_maghrib'], optional: true),
      kahfNight,
      // مساء الخميس (ليلة الجمعة) حتى منتصف الليل.
      CycleEntry(
        'المولد البرزنجي',
        [],
        mawlid: 'barzanji',
        when: When.weekdays({DateTime.thursday}, 'ليلة الجمعة'),
      ),
      // مساء الأحد (ليلة الاثنين) حتى منتصف الليل.
      CycleEntry(
        'مولد السمان',
        [],
        mawlid: 'samman',
        when: When.weekdays({DateTime.sunday}, 'ليلة الاثنين'),
      ),
    ],
  ),
  CycleWird(
    'bayn',
    'ما بين العشائين',
    'أوراد ما بين العشائين',
    ['bayn'],
    [
      _mathura,
      _ratib,
      CycleEntry('منظومة أسماء الله الحسنى', ['manzumat_asma_husna']),
    ],
  ),
  CycleWird(
    'isha',
    'العشاء',
    'ورد العِشاء',
    ['isha'],
    [
      CycleEntry('ورد العشاء', ['awrad_isha']),
      // مرة في الأسبوع: مساء الخميس، إن لم تُصلَّ من السبت الذي قبله.
      CycleEntry(
        'صلاة التسابيح',
        ['salat_tasabih'],
        when: When.weeklyUntilDone(DateTime.saturday, {
          DateTime.thursday,
        }, 'ليلة الجمعة'),
      ),
    ],
  ),
  CycleWird(
    'nabi',
    'الصلاة على النبي ﷺ',
    'الصلاة على النبي ﷺ',
    ['nabi'],
    [
      CycleEntry('سر الأسرار', ['sirr_asrar']),
      CycleEntry('الصلوات الطيبية', [
        'sigha_lahutiyya',
        'sigha_azama',
        'sigha_nuriyya',
        'sigha_ism_azam',
        'sigha_arsh_amjad',
        'sigha_miftah_maarif',
        'sigha_kamaliyya',
        'salat_awsaf',
      ]),
      CycleEntry('صلاة النقطة', ['sigha_nuqta']),
      CycleEntry('الصلوات الدرديرية', ['salawat_dardiriyya']),
    ],
    open: true,
  ),
  CycleWird(
    'sahar',
    'السَّحَر',
    'أوراد السَّحَر',
    ['sahar'],
    [
      _siyam,
      CycleEntry('نوافل السَّحَر', ['nawafil_sahar'], optional: true),
      CycleEntry('ورد السَّحَر', ['wird_sahar']),
      CycleEntry('الميمية', ['mimiyya']),
      CycleEntry('المنبهجة', ['munbahija']),
      CycleEntry('الذكر والدعاء', ['tahlil']),
    ],
  ),
  CycleWird(
    'subh',
    'الصبح',
    'أوراد الصُّبح',
    ['qabl_subh', 'subh'],
    [
      CycleEntry('ما قبل صلاة الصبح', ['awrad_qabl_subh']),
      CycleEntry('ورد الصبح', ['awrad_subh']),
      _mathura,
    ],
  ),
  CycleWird(
    'sabah',
    'الصباح',
    'أوراد الصَّباح',
    ['sabah'],
    [
      _musabbaat,
      _aman,
      _ratib,
    ],
  ),
  // أول وقت الضحى صلاة الإشراق، فتبدأ المجموعة بعد الشروق.
  CycleWird(
    'duha',
    'الضحى',
    'أوراد الضُّحى',
    ['ishraq', 'duha'],
    [
      // النوافل بترتيب الكتاب: سنة الإشراق قبل ورده، وما بعده قبل ورد الضحى.
      CycleEntry('نافلة الإشراق', ['nafilat_ishraq'], optional: true),
      CycleEntry('الإشراق', ['wird_ishraq']),
      CycleEntry('نوافل الضحى', ['nawafil_duha'], optional: true),
      CycleEntry('الضحى', ['wird_duha']),
      kahfDay,
      _muhasaba,
    ],
  ),
];

/// الأوراد الخاصة بيوم [d] لعرضها في التقويم (الصيام والموالد)،
/// لا التسابيح وسورة الكهف الأسبوعيتان.
List<String> specialOn(DateTime d) => [
  for (final w in dayCycle)
    for (final e in w.entriesOn(d))
      if (e.when != null && !e.when!.untilDone && e.surah == null)
        (e.when!.tag.isEmpty ? e.titleOn(d) : '${e.label} · ${e.when!.tag}'),
];

/// ترتيب «أوراد اليوم» في الرئيسية: من السحر إلى الصلاة على النبي ﷺ.
final dayList = [
  for (final k in [
    'sahar',
    'subh',
    'sabah',
    'duha',
    'dhuhr',
    'asr',
    'masa',
    'maghrib',
    'bayn',
    'isha',
    'nabi',
  ])
    dayCycle.firstWhere((w) => w.key == k),
];

/// أقسام تتكرر في أكثر من مجموعة (كالمسبعات صباحًا ومساءً)، فلكل قراءة إنجازها.
final Set<String> repeatedIds = () {
  final seen = <String>{}, twice = <String>{};
  for (final w in dayCycle) {
    for (final id in w.ids.toSet()) {
      if (!seen.add(id)) twice.add(id);
    }
  }
  return twice;
}();

/// المجموعات التي تضم قسمًا.
List<CycleWird> groupsOf(String id) => [
  for (final w in dayCycle)
    if (w.ids.contains(id)) w,
];

/// المجموعة التي يُحسب لها قسم مكرر فُتح من خارج «أوراد اليوم»:
/// آخر مجموعة تضمه بدأ وقتها، وإلا آخرها في اليوم.
String scopeFor(String id, DayTimes d, DateTime now) {
  final gs = groupsOf(id);
  CycleWird? best;
  for (final g in gs) {
    final t = d.startOf(g.slot);
    if (!t.isAfter(now) && (best == null || t.isAfter(d.startOf(best.slot)))) {
      best = g;
    }
  }
  best ??= gs.reduce(
    (a, b) => d.startOf(a.slot).isAfter(d.startOf(b.slot)) ? a : b,
  );
  return best.key;
}

/// المجموعة التي حان وقتها؛ وإن اكتملت وكانت التالية مفتوحة الوقت فهي التالية.
CycleWird currentCycleWird(String slot, bool Function(CycleWird) done) {
  final i = dayCycle.indexWhere((w) => w.slots.contains(slot));
  if (i < 0) return dayCycle.first;
  final w = dayCycle[i];
  final next = dayCycle[(i + 1) % dayCycle.length];
  if (done(w) && next.open) return next;
  return w;
}

/// المجموعة التي يقع فيها وقت ورد (لفتحها من التنبيه).
CycleWird? groupOfSlot(String slot) =>
    dayCycle.where((w) => w.slots.contains(slot)).firstOrNull;
