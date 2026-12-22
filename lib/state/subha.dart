/// صيغة من صيغ السبحة: مفتاح ثابت للحفظ، واسمها على زر الاختيار، ونصها.
class SubhaFormula {
  final String id, name, text;
  const SubhaFormula(this.id, this.name, this.text);
}

/// صيغ السبحة بالترتيب المعتمد.
const subhaList = [
  SubhaFormula(
    'kamaliya',
    'الصلاة الكمالية',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى سَيِّدِنَا مُحَمَّدٍ وَعَلَى آلِهِ عَدَدَ كَمَالِ اللَّهِ وَكَمَا يَلِيقُ بِكَمَالِهِ',
  ),
  SubhaFormula(
    'nuriya',
    'الصلاة النورية',
    'اللَّهُمَّ صَلِّ عَلَى سَيِّدِنَا مُحَمَّدٍ النُّورِ وَآلِهِ',
  ),
  SubhaFormula(
    'unsiya',
    'الصلاة الأنسية',
    'اللَّهُمَّ صَلِّ عَلَى سَيِّدِنَا مُحَمَّدٍ وَعَلَى آلِهِ وَسَلِّمْ',
  ),
  SubhaFormula(
    'ibrahimiya',
    'الصلاة الإبراهيمية',
    'اللَّهُمَّ صَلِّ عَلَى سَيِّدِنَا مُحَمَّدٍ وَعَلَى آلِ سَيِّدِنَا مُحَمَّدٍ كَمَا صَلَّيْتَ عَلَى سَيِّدِنَا إِبْرَاهِيمَ وَعَلَى آلِ سَيِّدِنَا إِبْرَاهِيمَ، وَبَارِكْ عَلَى سَيِّدِنَا مُحَمَّدٍ وَعَلَى آلِ سَيِّدِنَا مُحَمَّدٍ كَمَا بَارَكْتَ عَلَى سَيِّدِنَا إِبْرَاهِيمَ وَعَلَى آلِ سَيِّدِنَا إِبْرَاهِيمَ فِي الْعَالَمِينَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
  ),
  SubhaFormula(
    'istighfar',
    'الاستغفار',
    'أَسْتَغْفِرُ اللَّهَ الْغَفُورَ الرَّحِيمَ',
  ),
  SubhaFormula('hasbala', 'الحسبلة', 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ'),
  SubhaFormula('tahlil', 'التهليل', 'لَآ إِلَٰهَ إِلَّا اللَّهُ'),
  SubhaFormula('allah', 'الاسم المفرد', 'اللَّهُ'),
  // صيغة يكتبها المستخدم بنفسه، ونصها محفوظ في [SubhaState.custom].
  SubhaFormula(customSubhaId, 'صيغتي', ''),
];

/// مفتاح الصيغة التي يكتبها المستخدم.
const customSubhaId = 'custom';

/// موضع صيغة المستخدم في القائمة.
final customSubha = subhaList.indexWhere((f) => f.id == customSubhaId);

/// نصوص الصيغ بالترتيب.
final subhaFormulas = [for (final f in subhaList) f.text];

/// أسماء الصيغ على أزرار الاختيار وفي «وفائي».
final subhaShort = [for (final f in subhaList) f.name];

/// ترتيب الصيغ في الحفظ القديم الذي لم يكن يحفظ المفاتيح.
const _oldIds = [
  'kamaliya',
  'nuriya',
  'tahlil',
  'allah',
  'hasbala',
  'istighfar',
];

/// سرعة الجرد: ألف عدّة في الدقيقة.
const jardInterval = Duration(milliseconds: 60);

/// عدد الأيام التي يُحفظ إنجازها، وتكفي أربعة أسابيع في «وفائي».
const historyDays = 35;

/// حالة السبحة. العدّ محفوظ لكل يوم، فيبدأ كل يوم من الصفر عند منتصف الليل
/// ويبقى عدّ الأيام السابقة إنجازًا في «وفائي».
class SubhaState {
  int phrase;
  final List<bool> jard;
  final List<bool> wirdOn;
  final List<int> wird;
  final Map<String, List<int>> log;

  /// نص الصيغة التي كتبها المستخدم، فارغ إن لم يكتب شيئًا.
  String custom;

  SubhaState({
    this.phrase = 0,
    this.custom = '',
    List<bool>? jard,
    List<bool>? wirdOn,
    List<int>? wird,
    Map<String, List<int>>? log,
  }) : jard = jard ?? List.filled(subhaFormulas.length, false),
       wirdOn = wirdOn ?? List.filled(subhaFormulas.length, false),
       wird = wird ?? List.filled(subhaFormulas.length, 0),
       log = log ?? {};

  List<int> countsOn(String day) =>
      log[day] ?? List.filled(subhaFormulas.length, 0);

  /// نص الصيغة [k]، ولصيغة المستخدم ما كتبه.
  String text(int k) => k == customSubha ? custom : subhaList[k].text;

  int target(int k) => wirdOn[k] ? wird[k] : 0;

  bool reached(int k, String day) => target(k) > 0 && countsOn(day)[k] >= wird[k];

  void setCount(int k, String day, int v) {
    final l = log.putIfAbsent(day, () => List.filled(subhaFormulas.length, 0));
    l[k] = v;
    final days = log.keys.toList()..sort();
    while (days.length > historyDays) {
      log.remove(days.removeAt(0));
    }
  }

  Map<String, dynamic> toJson() => {
    'ids': [for (final f in subhaList) f.id],
    'phrase': phrase,
    'custom': custom,
    'jard': jard,
    'wirdOn': wirdOn,
    'wird': wird,
    'log': log,
  };

  factory SubhaState.fromJson(Map j) {
    // كل صيغة تأخذ ما حُفظ لها بمفتاحها، فلا يختلط العدّ إذا تغيّر الترتيب.
    final saved = j['ids'] is List ? (j['ids'] as List) : _oldIds;
    final from = [for (final f in subhaList) saved.indexOf(f.id)];
    List<T> list<T>(Object? v, T fill, T Function(Object?) f) => [
      for (final i in from)
        v is List && i >= 0 && i < v.length ? f(v[i]) : fill,
    ];
    int toInt(Object? x) => x is int ? x : 0;
    final oldPhrase = toInt(j['phrase']);
    final phrase = oldPhrase >= 0 && oldPhrase < saved.length
        ? from.indexOf(oldPhrase)
        : 0;
    return SubhaState(
      phrase: phrase < 0 ? 0 : phrase,
      custom: j['custom'] is String ? j['custom'] as String : '',
      jard: list(j['jard'], false, (x) => x == true),
      wirdOn: list(j['wirdOn'], false, (x) => x == true),
      wird: list(j['wird'], 0, toInt),
      log: {
        for (final e in (j['log'] as Map? ?? {}).entries)
          e.key as String: list(e.value, 0, toInt),
      },
    );
  }
}
