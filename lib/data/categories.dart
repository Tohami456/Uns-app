import '../ui/line_icon.dart';
import 'models.dart';

/// بند داخل تصنيف: ورد واحد، أو مجموعة صيغ، أو ورد لم يُضف نصه بعد.
class WirdEntry {
  final String label;
  final List<String> ids;
  final String icon;
  const WirdEntry(this.label, this.ids, this.icon);

  bool get pending => ids.isEmpty;

  List<Section> sections(AwradBook b) => [
    for (final id in ids) ...b.sections.where((s) => s.id == id),
  ];
}

class WirdCategory {
  final String title;
  final String icon;
  final int color;
  final List<WirdEntry> entries;
  const WirdCategory(this.title, this.icon, this.color, this.entries);

  String get subtitle => entries.map((e) => e.label).join('، ');
}

final wirdCategories = <WirdCategory>[
  WirdCategory('أوراد الصلوات المفروضة', Ic.mosque, 0xFF0B6E4F, [
    WirdEntry('الظهر', ['awrad_dhuhr'], Ic.noon),
    WirdEntry('العصر', ['awrad_asr'], Ic.afternoon),
    const WirdEntry('المغرب', ['awrad_maghrib'], Ic.sunset),
    const WirdEntry('العشاء', ['awrad_isha'], Ic.moon),
    const WirdEntry('الفجر', ['awrad_subh'], Ic.sunrise),
  ]),
  const WirdCategory('أوراد المساء', Ic.sunset, 0xFF6A3FA0, [
    WirdEntry('ورد الغروب', ['wird_ghurub'], Ic.sunset),
    WirdEntry('حزب النووي', ['hizb_nawawi'], Ic.shield),
    WirdEntry('راتب السعادة', ['ratib_saada'], Ic.moon),
  ]),
  const WirdCategory('أوراد السَّحَر', Ic.sahar, 0xFF1F5FBF, [
    WirdEntry('ورد السحر', ['wird_sahar'], Ic.sahar),
    WirdEntry('الميمية', ['mimiyya'], Ic.book),
    WirdEntry('المنبهجة', ['munbahija'], Ic.book),
    WirdEntry('التهليل', ['tahlil'], Ic.moon),
  ]),
  const WirdCategory('أوراد الصباح', Ic.sunrise, 0xFFC26E00, [
    WirdEntry('ما قبل الصبح', ['awrad_qabl_subh'], Ic.sahar),
    WirdEntry('الإشراق', ['wird_ishraq'], Ic.sunrise),
    WirdEntry('الضحى', ['wird_duha'], Ic.sunrise),
  ]),
  WirdCategory('الصلاة على الحبيب ﷺ', Ic.dome, 0xFFC0362C, [
    const WirdEntry('سر الأسرار', ['sirr_asrar'], Ic.dome),
    const WirdEntry('الصلوات الدرديرية', ['salawat_dardiriyya'], Ic.heart),
    const WirdEntry('صيغ مأثورة', [
      'dua_wa_salawat_mathura',
      'salat_awsaf',
      'salat_nuqta',
      'salat_nuriyya',
      'salat_jawhara',
      'salat_azama',
    ], Ic.book),
  ]),
  const WirdCategory('أذكار وتحصين', Ic.shield, 0xFF00573A, [
    WirdEntry('المسبعات', ['musabbaat_khadriyya'], Ic.shield),
    WirdEntry('حزب الأمان', ['hizb_aman'], Ic.shield),
    WirdEntry('الجيش المنصور', ['jaysh_mansur'], Ic.shield),
  ]),
];

/// المقدمة والخاتمة لا تُعرضان (وصاياهما في «وصايا» بالمكتبة)، والسند صورة في شاشته.
const hiddenSections = {'muqaddima', 'khatima', 'sanad'};

/// ما لا يندرج في التصنيفات يبقى في «منظومات وأدعية».
List<Section> bookExtras(AwradBook b) {
  final used = {
    for (final c in wirdCategories)
      for (final e in c.entries) ...e.ids,
  };
  return b.sections
      .where((s) => !used.contains(s.id) && !hiddenSections.contains(s.id))
      .toList();
}
