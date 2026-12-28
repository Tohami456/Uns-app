import '../ui/line_icon.dart';
import 'day_cycle.dart';
import 'models.dart';

/// بند داخل تصنيف: ورد واحد، أو مجموعة صيغ، أو ورد لم يُضف نصه بعد.
class WirdEntry {
  final String label;
  final List<String> ids;
  final String icon;

  /// نافلة لا تدخل في نسبة التصنيف في «وفائي».
  final bool optional;

  /// مجموعة «أوراد اليوم» التي يُقرأ فيها ورد يتكرر صباحًا ومساءً، فيُفتح
  /// بنصها ويُحسب إنجازه لها وحدها.
  final String? group;
  const WirdEntry(
    this.label,
    this.ids,
    this.icon, {
    this.optional = false,
    this.group,
  });

  CycleWird? get cycle =>
      group == null ? null : dayCycle.firstWhere((w) => w.key == group);

  bool get pending => ids.isEmpty;

  List<Section> sections(AwradBook b) => [
    for (final id in ids)
      if (group == null)
        ...b.sections.where((s) => s.id == id)
      else
        ?scopedSection(b, id, group!),
  ];
}

class WirdCategory {
  final String title;
  final String icon;
  final int color;
  final List<WirdEntry> entries;
  const WirdCategory(this.title, this.icon, this.color, this.entries);

  /// كل بنوده نوافل، فلا يُعرض في «وفائي».
  bool get optional => entries.every((e) => e.optional);

  /// أسماء البنود، وإذا كثرت اكتفى بأوائلها وتتبعها نقاط.
  String get subtitle => entries.length <= 4
      ? entries.map((e) => e.label).join('، ')
      : '${entries.take(3).map((e) => e.label).join('، ')}...';
}

final wirdCategories = <WirdCategory>[
  WirdCategory('أوراد الصلوات المفروضة', Ic.mosque, 0xFF0B6E4F, [
    WirdEntry('الظهر', ['awrad_dhuhr'], Ic.noon),
    WirdEntry('العصر', ['awrad_asr'], Ic.afternoon),
    const WirdEntry('المغرب', ['awrad_maghrib'], Ic.sunset),
    const WirdEntry('العشاء', ['awrad_isha'], Ic.moon),
    const WirdEntry('الفجر', ['awrad_subh'], Ic.sunrise),
  ]),
  // بترتيب اليوم من السحر، ثم الأسبوعية. ولها مواضعها أيضًا في «أوراد اليوم».
  WirdCategory('صلوات النوافل', Ic.rug, 0xFF1E7F8C, [
    const WirdEntry('نوافل السَّحَر', ['nawafil_sahar'], Ic.sahar, optional: true),
    // هي ورد ما قبل الصبح نفسه: سنة الفجر وما بعدها، فلا نص مستقل لها.
    const WirdEntry(
      'نافلة ما قبل الصبح',
      ['awrad_qabl_subh'],
      Ic.sunrise,
      optional: true,
    ),
    const WirdEntry('نافلة الإشراق', ['nafilat_ishraq'], Ic.sunrise, optional: true),
    WirdEntry('نوافل الضحى', ['nawafil_duha'], Ic.noon, optional: true),
    const WirdEntry(
      'نوافل ما بعد المغرب',
      ['nawafil_maghrib'],
      Ic.sunset,
      optional: true,
    ),
    const WirdEntry('صلاة التسابيح', ['salat_tasabih'], Ic.moon, optional: true),
  ]),
  const WirdCategory('أوراد المساء', Ic.sunset, 0xFF6A3FA0, [
    WirdEntry('ورد الغروب', ['wird_ghurub'], Ic.sunset),
    WirdEntry('حزب النووي', ['hizb_nawawi'], Ic.shield),
    WirdEntry('راتب السعادة', ['ratib_saada'], Ic.moon, group: 'bayn'),
  ]),
  const WirdCategory('أوراد السَّحَر', Ic.sahar, 0xFF1F5FBF, [
    WirdEntry('ورد السَّحَر', ['wird_sahar'], Ic.sahar),
    WirdEntry('الميمية', ['mimiyya'], Ic.book),
    WirdEntry('المنبهجة', ['munbahija'], Ic.book),
    WirdEntry('الذكر والدعاء', ['tahlil'], Ic.moon),
  ]),
  const WirdCategory('أوراد الصباح', Ic.sunrise, 0xFFC26E00, [
    WirdEntry(
      'المسبعات',
      ['musabbaat_khadriyya'],
      Ic.shield,
      group: 'sabah',
    ),
    WirdEntry('حزب الأمان', ['hizb_aman'], Ic.shield, group: 'sabah'),
    WirdEntry('راتب السعادة', ['ratib_saada'], Ic.sunrise, group: 'sabah'),
  ]),
  WirdCategory('أوراد الضحى', Ic.noon, 0xFF7A8B00, [
    const WirdEntry('الإشراق', ['wird_ishraq'], Ic.sunrise),
    const WirdEntry('الضحى', ['wird_duha'], Ic.sunrise),
  ]),
  WirdCategory('الصلاة على الحبيب ﷺ', Ic.dome, 0xFFC0362C, [
    const WirdEntry('سر الأسرار', ['sirr_asrar'], Ic.dome),
    const WirdEntry('الصلوات الدرديرية', ['salawat_dardiriyya'], Ic.heart),
    // صيغ مأثورة، كلٌّ بعنوانه: النقطة، ثم صلوات الشيخ أحمد الطيب، ثم الجوهرة.
    const WirdEntry('صلاة النقطة', ['sigha_nuqta'], Ic.heart),
    const WirdEntry('الصلاة اللاهوتية', ['sigha_lahutiyya'], Ic.heart),
    const WirdEntry('صلاة العظمة', ['sigha_azama'], Ic.heart),
    const WirdEntry('الصلاة النورية', ['sigha_nuriyya'], Ic.heart),
    const WirdEntry('صلاة اسم الله الأعظم', ['sigha_ism_azam'], Ic.heart),
    const WirdEntry('صلاة العرش الأمجد', ['sigha_arsh_amjad'], Ic.heart),
    const WirdEntry('صلاة مفتاح المعارف', ['sigha_miftah_maarif'], Ic.heart),
    const WirdEntry('الصلاة الكمالية', ['sigha_kamaliyya'], Ic.heart),
    const WirdEntry('صلاة الأوصاف', ['salat_awsaf'], Ic.heart),
    const WirdEntry('صلاة الجوهرة', ['salat_jawhara'], Ic.heart),
    const WirdEntry('دعاء وصلوات مأثورة', ['dua_wa_salawat_mathura'], Ic.book),
  ]),
  const WirdCategory('أذكار وتحصين', Ic.shield, 0xFF00573A, [
    WirdEntry('المسبعات', ['musabbaat_khadriyya'], Ic.shield),
    WirdEntry('حزب الأمان', ['hizb_aman'], Ic.shield),
    WirdEntry('الجيش المنصور', ['jaysh_mansur'], Ic.shield),
  ]),
  // من الكتاب، تُقرأ ضمن ورد الغروب وراتب السعادة؛ ومكانها هنا مع الأوراد.
  const WirdCategory('منظومات وأدعية', Ic.dua, 0xFF8A5A14, [
    WirdEntry('منظومة الحروف', ['manzumat_huruf'], Ic.book),
    WirdEntry('دعاء مبارك', ['dua_mubarak'], Ic.dua),
    WirdEntry('التوسل السماني', ['tawassul_sammani'], Ic.dua),
    WirdEntry('رائية الأستاذ عبد المحمود', ['raiyya_abdelmahmoud'], Ic.book),
    WirdEntry('رائية الشيخ الفاتح', ['raiyya_fatih'], Ic.book),
    WirdEntry('السينية', ['siniyya'], Ic.book),
    WirdEntry('الذكر والدعاء', ['dhikr_dua'], Ic.dua),
    WirdEntry('منظومة الأسماء الحسنى', ['manzumat_asma_husna'], Ic.book),
  ]),
];

/// المقدمة والخاتمة لا تُعرضان (وصاياهما في «وصايا»)، والسند صورة في شاشته.
const hiddenSections = {'muqaddima', 'khatima', 'sanad'};

/// صيغ من ورد المغرب لها نسخة مستقلة بتعريفها في «الصلاة على الحبيب ﷺ»،
/// فلا تتكرر في «منظومات وأدعية» (وتبقى في ورد المغرب كما هي).
const maghribOnly = {'salat_nuqta', 'salat_azama', 'salat_nuriyya'};

/// أقسام الكتاب التي لم تُوضع في أي تصنيف (يجب أن تكون فارغة؛ يتحقق منها الاختبار).
List<Section> bookExtras(AwradBook b) {
  final used = {
    for (final c in wirdCategories)
      for (final e in c.entries) ...e.ids,
  };
  return b.sections
      .where(
        (s) =>
            !used.contains(s.id) &&
            !hiddenSections.contains(s.id) &&
            !maghribOnly.contains(s.id),
      )
      .toList();
}

/// عنوان التصنيف الذي يضم القسم، إن وُجد.
String? categoryTitleOf(String id) {
  for (final c in wirdCategories) {
    if (c.entries.any((e) => e.ids.contains(id))) return c.title;
  }
  return null;
}
