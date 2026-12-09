import 'models.dart';

/// ورد من أوراد اليوم والليلة كما يظهر في شريط الرئيسية.
/// [slot] هو وقت الورد في جدول المواقيت، و[ids] أقسامه من الكتاب بالترتيب.
class CycleWird {
  final String key, label, slot;
  final List<String> ids;
  const CycleWird(this.key, this.label, this.slot, this.ids);

  List<Section> sections(AwradBook b) => [
    for (final id in ids) ...b.sections.where((s) => s.id == id),
  ];
}

/// أوراد اليوم والليلة مرتبة بدءًا من الظهر، كما طلب المستخدم.
const dayCycle = <CycleWird>[
  CycleWird('dhuhr', 'الظهر', 'dhuhr', ['awrad_dhuhr']),
  CycleWird('asr', 'العصر', 'asr', ['awrad_asr']),
  CycleWird('ghurub', 'الغروب', 'ghurub', [
    'wird_ghurub',
    'hizb_nawawi',
    'manzumat_huruf',
    'musabbaat_khadriyya',
    'hizb_aman',
    'dua_mubarak',
  ]),
  CycleWird('maghrib', 'المغرب', 'maghrib', ['awrad_maghrib']),
  CycleWird('ratib', 'راتب السعادة', 'maghrib', [
    'ratib_saada',
    'tawassul_sammani',
    'salat_nuqta',
    'salat_nuriyya',
    'raiyya_abdelmahmoud',
    'salat_jawhara',
    'raiyya_fatih',
    'salat_azama',
    'siniyya',
    'manzumat_asma_husna',
    'dua_wa_salawat_mathura',
  ]),
  CycleWird('isha', 'العشاء', 'isha', ['awrad_isha']),
  CycleWird('nabi', 'الصلاة على النبي ﷺ', 'isha', [
    'sirr_asrar',
    'salat_awsaf',
    'salawat_dardiriyya',
  ]),
  CycleWird('sahar', 'السحر', 'sahar', [
    'wird_sahar',
    'mimiyya',
    'munbahija',
    'tahlil',
  ]),
  CycleWird('subh', 'الصبح', 'qabl_subh', ['awrad_qabl_subh', 'awrad_subh']),
  CycleWird('ishraq', 'الإشراق', 'ishraq', ['wird_ishraq']),
  CycleWird('duha', 'الضحى', 'duha', ['wird_duha']),
];

/// الورد الذي حان وقته: أول ورد غير مكتمل من أوراد الوقت الحالي،
/// وإن اكتملت كلها فآخرها.
CycleWird currentCycleWird(String slot, bool Function(CycleWird) done) {
  final slotOf = {
    'qabl_subh': 'qabl_subh',
    'subh': 'qabl_subh',
  };
  final s = slotOf[slot] ?? slot;
  final list = dayCycle.where((w) => w.slot == s).toList();
  if (list.isEmpty) return dayCycle.first;
  return list.firstWhere((w) => !done(w), orElse: () => list.last);
}
