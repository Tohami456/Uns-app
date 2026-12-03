/// صيغ السبحة بالترتيب المعتمد.
const subhaFormulas = [
  'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى سَيِّدِنَا مُحَمَّدٍ وَعَلَى آلِهِ عَدَدَ كَمَالِ اللَّهِ وَكَمَا يَلِيقُ بِكَمَالِهِ',
  'اللَّهُمَّ صَلِّ عَلَى سَيِّدِنَا مُحَمَّدٍ النُّورِ وَآلِهِ',
  'لَآ إِلَٰهَ إِلَّا اللَّهُ',
  'اللَّهُ',
  'حَسْبُنَا ٱللَّهُ وَنِعْمَ ٱلْوَكِيلُ',
  'أَسْتَغْفِرُ اللَّهَ الْغَفُورَ الرَّحِيمَ',
];

/// العناوين المختصرة على أزرار الاختيار.
const subhaShort = [
  'عَدَدَ كَمَالِ اللَّهِ',
  'مُحَمَّدٍ النُّورِ',
  'لَآ إِلَٰهَ إِلَّا اللَّهُ',
  'اللَّهُ',
  'حَسْبُنَا ٱللَّهُ',
  'أَسْتَغْفِرُ اللَّهَ',
];

/// سرعة الجرد: ١٢٠ عدّة في الدقيقة.
const jardInterval = Duration(milliseconds: 500);

/// حالة السبحة. العدّ محفوظ لكل يوم، فيبدأ كل يوم من الصفر عند منتصف الليل
/// ويبقى عدّ الأيام السابقة إنجازًا في «وفائي».
class SubhaState {
  int phrase;
  final List<bool> jard;
  final List<bool> wirdOn;
  final List<int> wird;
  final Map<String, List<int>> log;

  SubhaState({
    this.phrase = 0,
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

  int target(int k) => wirdOn[k] ? wird[k] : 0;

  bool reached(int k, String day) => target(k) > 0 && countsOn(day)[k] >= wird[k];

  void setCount(int k, String day, int v) {
    final l = log.putIfAbsent(day, () => List.filled(subhaFormulas.length, 0));
    l[k] = v;
    final days = log.keys.toList()..sort();
    while (days.length > 14) {
      log.remove(days.removeAt(0));
    }
  }

  Map<String, dynamic> toJson() => {
    'phrase': phrase,
    'jard': jard,
    'wirdOn': wirdOn,
    'wird': wird,
    'log': log,
  };

  factory SubhaState.fromJson(Map j) {
    final n = subhaFormulas.length;
    List<T> list<T>(Object? v, T fill, T Function(Object?) f) => [
      for (var i = 0; i < n; i++)
        v is List && i < v.length ? f(v[i]) : fill,
    ];
    int toInt(Object? x) => x is int ? x : 0;
    return SubhaState(
      phrase: toInt(j['phrase']).clamp(0, n - 1),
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
