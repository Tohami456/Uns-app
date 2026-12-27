// نموذج بيانات الأوراد كما في assets/data/awrad.min.json
//
// أنواع البنود: s عنوان فرعي، x نص، i توجيه، p منظومة، d تعريف بالصيغة يسبقها (خط أصغر).
// أجزاء النص: k = r (يُتلى) أو n (ملاحظة)، x النص، c العدد، raw صيغة العدد في الكتاب،
// q = 1 إذا كان قرآنًا، rs = [بداية، نهاية] الجزء الذي يُكرَّر وحده من النص.

/// اسم الشيخ كاملًا مع لقبه، مثل «الشيخ أحمد الدردير» لا «أحمد الدردير».
const _fullNames = {
  'الشيخ أحمد الطيب': 'الشيخ أحمد الطيب بن البشير',
  'الأستاذ عبد المحمود': 'الأستاذ الشيخ عبد المحمود نور الدائم',
  'أبو البركات أحمد الدردير': 'الشيخ أبو البركات أحمد الدردير',
};
const _titles = ['الشيخ', 'الإمام', 'الأستاذ', 'السيد', 'سيدي'];

String? fullName(String? n) {
  if (n == null) return null;
  final t = n.trim();
  if (t.isEmpty) return t;
  final mapped = _fullNames[t];
  if (mapped != null) return mapped;
  if (_titles.any((x) => t.startsWith(x))) return t;
  return 'الشيخ $t';
}

class WirdPart {
  final bool isNote;
  final String text;
  final int count;
  final String? raw;
  final bool quran;
  final List<int>? repeatSpan;

  const WirdPart({
    required this.isNote,
    required this.text,
    this.count = 0,
    this.raw,
    this.quran = false,
    this.repeatSpan,
  });

  bool get counted => count > 1;

  factory WirdPart.fromJson(Map<String, dynamic> j) => WirdPart(
    isNote: j['k'] == 'n',
    text: j['x'] as String? ?? '',
    count: (j['c'] as num?)?.toInt() ?? 0,
    raw: j['raw'] as String?,
    quran: j['q'] == 1,
    repeatSpan: (j['rs'] as List?)?.map((e) => (e as num).toInt()).toList(),
  );
}

class Verse {
  final List<String> halves;
  final int count;
  const Verse(this.halves, this.count);
  bool get counted => count > 1;
}

enum ItemType { subheading, text, instruction, poem, intro, table }

class WirdItem {
  final ItemType type;
  final String? heading;
  final List<WirdPart> parts;
  final List<Verse> verses;

  /// صفوف جدول (البيان، العدد) لنوع [ItemType.table]؛ صف عدده 0 عنوان فرعي.
  final List<(String, int)> rows;

  /// مجموعة لا يُقرأ البند إلا في وردها (مثل 'sabah')؛ ولا شيء لما يُقرأ دائمًا.
  final String? only;

  const WirdItem({
    required this.type,
    this.only,
    this.heading,
    this.parts = const [],
    this.verses = const [],
    this.rows = const [],
  });

  factory WirdItem.fromJson(Map<String, dynamic> j) {
    final t = j['t'];
    switch (t) {
      case 's':
        return WirdItem(type: ItemType.subheading, heading: j['x'] as String?);
      case 'g':
        return WirdItem(
          type: ItemType.table,
          heading: j['x'] as String?,
          rows: [
            for (final r in (j['r'] as List))
              ((r as List)[0] as String, (r[1] as num).toInt()),
          ],
        );
      case 'p':
        return WirdItem(
          type: ItemType.poem,
          verses: [
            for (final v in (j['v'] as List))
              Verse(
                List<String>.from((v as Map)['h'] as List),
                (v['c'] as num?)?.toInt() ?? 0,
              ),
          ],
        );
      default:
        return WirdItem(
          only: j['only'] as String?,
          type: switch (t) {
            'i' => ItemType.instruction,
            'd' => ItemType.intro,
            _ => ItemType.text,
          },
          parts: [
            for (final p in (j['p'] as List? ?? []))
              WirdPart.fromJson(Map<String, dynamic>.from(p as Map)),
          ],
        );
    }
  }

  /// النص المقروء صوتيًا.
  String get speakText {
    if (type == ItemType.poem) {
      return verses.map((v) => v.halves.join('، ')).join('. ');
    }
    return parts.where((p) => !p.isNote).map((p) => p.text).join(' ');
  }
}

/// أجزاء متتالية تُعرض في فقرة واحدة: علامة * في آخر الجزء لا تقطع السطر،
/// فيستمر النص بعدها في السطر نفسه كما في الكتاب.
///
/// وفي [joinVerses] تتصل كذلك الآيات المتتالية، كل آية بقوسيها.
///
/// لا يدخل في الفقرة المتصلة إلا جزء يُتلى بلا عدّاد ولا عدد مكتوب تحته؛
/// فالجزء المعدود يبقى في كتلته لأن لعدّاده واجهته.
/// تعيد مجموعات من أرقام الأجزاء بترتيبها، دون حذف أو تغيير.
List<List<int>> flowRuns(
  List<WirdPart> parts, {
  required bool slotted,
  bool joinVerses = false,
}) {
  bool plain(WirdPart p) =>
      !p.isNote && p.raw == null && !(p.counted && slotted);
  bool starEnd(WirdPart p) => p.text.trimRight().endsWith('*');
  final verseEnd = RegExp(r'﴾[\s.]*$');
  bool versesMeet(WirdPart a, WirdPart b) =>
      joinVerses &&
      verseEnd.hasMatch(a.text) &&
      b.text.trimLeft().startsWith('﴿');
  final runs = <List<int>>[];
  var i = 0;
  while (i < parts.length) {
    final run = [i];
    while (plain(parts[run.last]) &&
        run.last + 1 < parts.length &&
        plain(parts[run.last + 1]) &&
        (starEnd(parts[run.last]) ||
            versesMeet(parts[run.last], parts[run.last + 1]))) {
      run.add(run.last + 1);
    }
    runs.add(run);
    i = run.last + 1;
  }
  return runs;
}

/// مفتاح عدّاد: للنص "بند.جزء" وللمنظومة "بندvبيت" (مطابق للنموذج الأولي).
class Counter {
  final String key;
  final int target;
  const Counter(this.key, this.target);
}

/// قطعة تُتلى من الورد (جزء نص أو بيت)، وموضعها فيه بعدد الحروف.
class ReadUnit {
  final String key;
  final int start, end;

  /// عدد تكرارها إن كان لها عدّاد، وإلا صفر.
  final int target;
  const ReadUnit(this.key, this.start, this.end, this.target);
  int get size => end - start;
}

class Section {
  final int index;
  final String id;
  final String title;
  final String kind;
  final String? slot;
  final String? author;
  final List<WirdItem> items;
  late final List<Counter> counters = _counters();

  /// ما يُتلى من الورد بترتيبه؛ الملاحظات والتوجيهات لا تدخل فيه.
  late final List<ReadUnit> units = _units();
  late final Map<String, ReadUnit> unitByKey = {for (final u in units) u.key: u};
  int get readLength => units.isEmpty ? 0 : units.last.end;

  /// آخر ما في الورد ذكر معدود لا نص بعده، فتمام العدّ تمام القراءة.
  late final bool endsWithCounter = _endsWithCounter();

  /// المجموعة التي يُحسب لها إنجاز هذه القراءة، للقسم المكرر في أكثر من مجموعة.
  final String? scope;

  Section({
    required this.index,
    required this.id,
    required this.title,
    required this.kind,
    required this.slot,
    required this.author,
    required List<WirdItem> items,
    this.scope,
  }) : _allItems = items,
       items = [
         for (final i in items)
           if (i.only == null || i.only == scope) i,
       ];

  /// كل بنود القسم، ومنها ما يخص مجموعة بعينها.
  final List<WirdItem> _allItems;

  /// مفتاح حفظ التقدم: المعرّف، أو «المجموعة/المعرّف» للقسم المكرر.
  String get progressKey => scope == null ? id : '$scope/$id';

  /// القسم نفسه محسوبًا إنجازه لمجموعة بعينها.
  Section inGroup(String group) => Section(
    index: index,
    id: id,
    title: title,
    kind: kind,
    slot: slot,
    author: author,
    items: _allItems,
    scope: group,
  );

  List<Counter> _counters() {
    final out = <Counter>[];
    for (var ii = 0; ii < items.length; ii++) {
      final it = items[ii];
      for (var pi = 0; pi < it.parts.length; pi++) {
        if (it.parts[pi].counted) {
          out.add(Counter('$ii.$pi', it.parts[pi].count));
        }
      }
      for (var vi = 0; vi < it.verses.length; vi++) {
        if (it.verses[vi].counted) {
          out.add(Counter('${ii}v$vi', it.verses[vi].count));
        }
      }
    }
    return out;
  }

  List<ReadUnit> _units() {
    final out = <ReadUnit>[];
    var at = 0;
    void add(String key, int length, int count) {
      if (length == 0) return;
      final target = count > 1 && slot != null ? count : 0;
      out.add(ReadUnit(key, at, at += length, target));
    }

    for (var ii = 0; ii < items.length; ii++) {
      final it = items[ii];
      if (it.type == ItemType.text) {
        for (final (pi, p) in it.parts.indexed) {
          if (!p.isNote) add('$ii.$pi', p.text.length, p.count);
        }
      }
      for (final (vi, v) in it.verses.indexed) {
        add('${ii}v$vi', v.halves.join().length, v.count);
      }
    }
    return out;
  }

  bool _endsWithCounter() {
    if (slot == null || items.isEmpty) return false;
    final it = items.last;
    if (it.type == ItemType.poem) return it.verses.lastOrNull?.counted ?? false;
    return it.parts.lastOrNull?.counted ?? false;
  }

  factory Section.fromJson(int index, Map<String, dynamic> j) => Section(
    index: index,
    id: j['id'] as String,
    title: j['title'] as String,
    kind: j['kind'] as String? ?? '',
    slot: j['slot'] as String?,
    author: fullName(j['author'] as String?),
    items: [
      for (final it in (j['items'] as List))
        WirdItem.fromJson(Map<String, dynamic>.from(it as Map)),
    ],
  );
}

/// أوقات أُضيفت في التطبيق وليست في الكتاب.
const extraSlotNames = {
  'sabah': 'الصباح',
  'bayn': 'ما بين العشائين',
  'nabi': 'الصلاة على النبي ﷺ',
};

class SlotInfo {
  final String id;
  final String name;
  const SlotInfo(this.id, this.name);
}

class AwradBook {
  final String title;
  final String tariqa;
  final String editor;
  final String waqf;
  final List<SlotInfo> slots;
  final List<Section> sections;

  AwradBook({
    required this.title,
    required this.tariqa,
    required this.editor,
    required this.waqf,
    required this.slots,
    required this.sections,
  });

  List<Section> bySlot(String slot) =>
      sections.where((s) => s.slot == slot).toList();

  String slotName(String id) =>
      slots.where((s) => s.id == id).firstOrNull?.name ??
      extraSlotNames[id] ??
      id;

  factory AwradBook.fromJson(Map<String, dynamic> j) {
    final b = Map<String, dynamic>.from(j['book'] as Map);
    final secs = j['sections'] as List;
    return AwradBook(
      title: b['title'] as String? ?? '',
      tariqa: b['tariqa'] as String? ?? '',
      editor: b['editor'] as String? ?? '',
      waqf: b['waqf'] as String? ?? '',
      slots: [
        for (final s in (j['slots'] as List))
          SlotInfo((s as Map)['id'] as String, s['name'] as String),
      ],
      sections: [
        for (var i = 0; i < secs.length; i++)
          Section.fromJson(i, Map<String, dynamic>.from(secs[i] as Map)),
      ],
    );
  }
}
