import 'dart:convert';

import '../services/times.dart';

/// نص من مكتبة النصوص المتجددة: آية أو حديث أو أبيات من الديوان.
class Nass {
  final String id, kind, text, source;

  /// أبيات الشعر: [صدر، عجز].
  final List<(String, String)> verses;
  const Nass({
    required this.id,
    required this.kind,
    required this.source,
    this.text = '',
    this.verses = const [],
  });

  bool get isQuran => kind == 'quran';
  bool get isShiir => kind == 'shiir';

  factory Nass.fromJson(Map j) => Nass(
    id: j['id'] as String,
    kind: j['kind'] as String,
    source: j['source'] as String,
    text: (j['text'] ?? '') as String,
    verses: [
      for (final v in (j['verses'] ?? const []) as List)
        ((v as List)[0] as String, v[1] as String),
    ],
  );
}

/// مجموعة نصوص لها وقت تظهر فيه.
class NassGroup {
  final String id, title;
  final List<Nass> items;

  /// أوقات الأوراد التي تظهر فيها.
  final List<String> slots;

  /// نصوص عامة تُخلط بنصوص كل وقت.
  final bool any;

  /// 'jumua': من مغرب الخميس إلى مغرب الجمعة.
  final String? weekly;

  /// مناسبة سنوية [شهر، يوم] بالهجري.
  final (int, int)? hijri;

  /// المناسبة ليلية: من مغرب اليوم السابق إلى فجر يومها.
  final bool night;

  /// موسم يشمل الشهر الهجري كله.
  final int? month;

  /// موسم من أيام شهر: (شهر، من، إلى).
  final (int, int, int)? range;

  const NassGroup({
    required this.id,
    required this.title,
    required this.items,
    this.slots = const [],
    this.any = false,
    this.weekly,
    this.hijri,
    this.night = false,
    this.month,
    this.range,
  });

  factory NassGroup.fromJson(Map j) {
    final w = j['when'] as Map;
    final h = w['hijri'] as List?;
    final r = w['hijri_range'] as List?;
    return NassGroup(
      id: j['id'] as String,
      title: j['title'] as String,
      items: [for (final i in j['items'] as List) Nass.fromJson(i as Map)],
      slots: [for (final s in (w['slots'] ?? const []) as List) s as String],
      any: w['any'] == true,
      weekly: w['weekly'] as String?,
      hijri: h == null ? null : (h[0] as int, h[1] as int),
      night: w['night'] == true,
      month: w['month'] as int?,
      range: r == null ? null : (r[0] as int, r[1] as int, r[2] as int),
    );
  }

  /// العنوان بلا الشرح الذي بين قوسين.
  String get shortTitle => title.replaceAll(RegExp(r'\s*\(.*\)'), '');
}

/// ما يلزم لاختيار النص: الوقت الحالي واليوم الهجري.
class NassMoment {
  /// ورد الوقت الحالي (sahar، subh، dhuhr...).
  final String slot;

  /// التاريخ الهجري لليوم الميلادي الحالي ولغده.
  final HDate today, tomorrow;

  /// بعد مغرب اليوم، وقبل فجره.
  final bool afterMaghrib, beforeFajr;

  /// 1 = الاثنين ... 7 = الأحد.
  final int weekday;
  const NassMoment({
    required this.slot,
    required this.today,
    required this.tomorrow,
    required this.afterMaghrib,
    required this.beforeFajr,
    required this.weekday,
  });
}

/// النص المختار ومجموعته.
typedef NassPick = ({Nass nass, NassGroup group});

class NususLibrary {
  final List<NassGroup> groups;
  const NususLibrary(this.groups);

  factory NususLibrary.parse(String raw) {
    final j = jsonDecode(raw) as Map;
    return NususLibrary([
      for (final g in j['groups'] as List) NassGroup.fromJson(g as Map),
    ]);
  }

  bool _matches((int, int) md, HDate h) => md.$1 == h.m && md.$2 == h.d;

  /// مناسبة الآن: الليلية من المغرب إلى الفجر، وغيرها طوال يومها.
  List<NassGroup> occasionsAt(NassMoment t) => [
    for (final g in groups)
      if (g.hijri != null &&
          (g.night
              ? (t.afterMaghrib && _matches(g.hijri!, t.tomorrow)) ||
                    (t.beforeFajr && _matches(g.hijri!, t.today))
              : _matches(g.hijri!, t.today)))
        g,
  ];

  /// المواسم: الشهر كله، أو أيام منه، أو الجمعة (من مغرب الخميس إلى مغربها).
  List<NassGroup> seasonsAt(NassMoment t) => [
    for (final g in groups)
      if ((g.month != null && g.month == t.today.m) ||
          (g.range != null &&
              g.range!.$1 == t.today.m &&
              t.today.d >= g.range!.$2 &&
              t.today.d <= g.range!.$3) ||
          (g.weekly == 'jumua' &&
              ((t.weekday == DateTime.thursday && t.afterMaghrib) ||
                  (t.weekday == DateTime.friday && !t.afterMaghrib))))
        g,
  ];

  /// مجموعات الوقت الحالي.
  List<NassGroup> slotAt(NassMoment t) => [
    for (final g in groups)
      if (g.slots.contains(t.slot)) g,
  ];

  /// النصوص العامة.
  List<NassGroup> get general => [
    for (final g in groups)
      if (g.any) g,
  ];

  static List<NassPick> _flat(List<NassGroup> gs) => [
    for (final g in gs)
      for (final n in g.items) (nass: n, group: g),
  ];

  /// النص رقم [n]: المناسبة وحدها إن وُجدت، والموسم يتناوب مع الوقت، وإلا الوقت.
  NassPick? pick(NassMoment t, int n) {
    final occ = _flat(occasionsAt(t));
    if (occ.isNotEmpty) return occ[n % occ.length];
    final slot = _flat(slotAt(t));
    final season = _flat(seasonsAt(t));
    if (season.isNotEmpty && (slot.isEmpty || n.isEven)) {
      return season[(n ~/ 2) % season.length];
    }
    return _slotPick(slot, _flat(general), season.isEmpty ? n : n ~/ 2);
  }

  /// نصان من الوقت ثم نص عام.
  static NassPick? _slotPick(List<NassPick> slot, List<NassPick> gen, int n) {
    final k = n ~/ 3, r = n % 3;
    if (gen.isNotEmpty && (r == 2 || slot.isEmpty)) return gen[k % gen.length];
    if (slot.isEmpty) return null;
    return slot[(2 * k + r) % slot.length];
  }
}

/// أوقات «الصباح» و«ما بين العشائين» و«الصلاة على النبي ﷺ» أُضيفت بعد مكتبة
/// النصوص، فتأخذ نصوص الصبح والمغرب والعشاء.
String nususSlot(String slot) =>
    const {'sabah': 'subh', 'bayn': 'maghrib', 'nabi': 'isha'}[slot] ?? slot;
