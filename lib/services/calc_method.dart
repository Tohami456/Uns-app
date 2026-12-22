import 'package:adhan/adhan.dart';

import '../state/prefs.dart';
import 'times.dart';

/// طريقة لحساب مواقيت الصلاة.
class CalcMethod {
  final String id;
  final String name;
  final double fajr;

  /// زاوية العشاء، أو null إن كان العشاء بمدة ثابتة بعد المغرب.
  final double? isha;
  final CalculationParameters Function() params;
  const CalcMethod(this.id, this.name, this.fajr, this.isha, this.params);
}

final calcMethods = <CalcMethod>[
  CalcMethod(
    'egyptian',
    'الهيئة المصرية العامة للمساحة',
    19.5,
    17.5,
    CalculationMethod.egyptian.getParameters,
  ),
  CalcMethod(
    'umm_al_qura',
    'أم القرى',
    18.5,
    null,
    CalculationMethod.umm_al_qura.getParameters,
  ),
  CalcMethod(
    'mwl',
    'رابطة العالم الإسلامي',
    18,
    17,
    CalculationMethod.muslim_world_league.getParameters,
  ),
  CalcMethod(
    'karachi',
    'جامعة العلوم الإسلامية بكراتشي',
    18,
    18,
    CalculationMethod.karachi.getParameters,
  ),
  CalcMethod(
    'isna',
    'أمريكا الشمالية ISNA',
    15,
    15,
    CalculationMethod.north_america.getParameters,
  ),
  CalcMethod(
    'dubai',
    'الإمارات (دبي)',
    18.2,
    18.2,
    CalculationMethod.dubai.getParameters,
  ),
  CalcMethod(
    'kuwait',
    'الكويت',
    18,
    17.5,
    CalculationMethod.kuwait.getParameters,
  ),
  CalcMethod('qatar', 'قطر', 18, null, CalculationMethod.qatar.getParameters),
  CalcMethod(
    'turkey',
    'رئاسة الشؤون الدينية التركية',
    18,
    17,
    CalculationMethod.turkey.getParameters,
  ),
  CalcMethod(
    'singapore',
    'سنغافورة وإندونيسيا',
    20,
    18,
    CalculationMethod.singapore.getParameters,
  ),
  CalcMethod('morocco', 'وزارة الأوقاف المغربية', 19, 17, _morocco),
];

/// ليست في حزمة adhan: الفجر ١٩ والعشاء ١٧، مع احتياط ٥ دقائق للظهر والمغرب.
CalculationParameters _morocco() => CalculationParameters(
  fajrAngle: 19,
  ishaAngle: 17,
).withMethodAdjustments(PrayerAdjustments(dhuhr: 5, maghrib: 5));

/// قيمة [Prefs.method] حين يُترك الاختيار للتطبيق.
const autoMethod = 'auto';

/// البلاد التي لها طريقة بعينها. ما عداها: أفريقيا على المصرية، والباقي على الرابطة.
const _byCountry = {
  'SA': 'umm_al_qura',
  'YE': 'umm_al_qura',
  'BH': 'umm_al_qura',
  'AE': 'dubai',
  'KW': 'kuwait',
  'QA': 'qatar',
  'SY': 'egyptian',
  'LB': 'egyptian',
  'PS': 'egyptian',
  'IQ': 'egyptian',
  // زاويتا الفجر والعشاء فيها ١٨ و١٨، وهما زاويتا كراتشي.
  'JO': 'karachi',
  'OM': 'karachi',
  'TN': 'karachi',
  'MY': 'karachi',
  'PK': 'karachi',
  'IN': 'karachi',
  'BD': 'karachi',
  'AF': 'karachi',
  // ١٨ و١٧ كالرابطة.
  'DZ': 'mwl',
  'MA': 'morocco',
  'EH': 'morocco',
  'TR': 'turkey',
  'SG': 'singapore',
  'ID': 'singapore',
  'BN': 'singapore',
  'US': 'isna',
  'CA': 'isna',
};

const _africa = {
  'AO', 'BF', 'BI', 'BJ', 'BW', 'CD', 'CF', 'CG', 'CI', 'CM', 'CV', 'DJ', //
  'EG', 'ER', 'ET', 'GA', 'GH', 'GM', 'GN', 'GQ', 'GW', 'KE', 'KM', 'LR', //
  'LS', 'LY', 'MG', 'ML', 'MR', 'MU', 'MW', 'MZ', 'NA', 'NE', 'NG', 'RE', //
  'RW', 'SC', 'SD', 'SL', 'SN', 'SO', 'SS', 'ST', 'SZ', 'TD', 'TG', 'TZ', //
  'UG', 'YT', 'ZA', 'ZM', 'ZW',
};

/// الطريقة المناسبة لبلد برمزه (ISO). البلد المجهول يبقى على المصرية.
String methodForCountry(String code) {
  final c = code.toUpperCase();
  if (c.isEmpty || _africa.contains(c)) return 'egyptian';
  return _byCountry[c] ?? 'mwl';
}

/// بلد المستخدم: من موقع الجهاز، أو من المدينة التي اختارها. فارغ إن لم يُعرف.
({String code, String name}) countryOf(Prefs p) {
  if (p.country.isNotEmpty) return (code: p.country, name: p.countryName);
  for (final x in cities) {
    if (x.id == p.cityId) return (code: x.country, name: x.countryName);
  }
  return (code: '', name: '');
}

CalcMethod _byId(String id) =>
    calcMethods.firstWhere((m) => m.id == id, orElse: () => calcMethods.first);

/// الطريقة التي يقترحها التطبيق لبلد المستخدم.
CalcMethod suggestedMethod(Prefs p) =>
    _byId(methodForCountry(countryOf(p).code));

/// الطريقة المعمول بها: اختيار المستخدم إن اختار، وإلا فالمقترحة لبلده.
CalcMethod activeMethod(Prefs p) =>
    p.method == autoMethod ? suggestedMethod(p) : _byId(p.method);

/// [ramadan]: العشاء في تقويم أم القرى بعد المغرب بـ١٢٠ دقيقة في رمضان بدل ٩٠.
CalculationParameters calcParams(Prefs p, {bool ramadan = false}) {
  final m = activeMethod(p);
  final params = m.params();
  params.madhab = p.hanafiAsr ? Madhab.hanafi : Madhab.shafi;
  if (ramadan && m.id == 'umm_al_qura') params.adjustments.isha = 30;
  return params;
}
