import '../services/times.dart';
import '../state/app_state.dart';
import 'day_cycle.dart';
import 'fasting.dart';

/// الأوراد الإضافية التي لا تأتي كل يوم: المولد وسورة الكهف والصيام المستحب وصلاة التسابيح،
/// ومعها المناسبات السنوية. منها تنبيهاتها المستقلة وشريطها في أعلى الرئيسية.
enum SpecialKind { mawlid, kahf, fast, tasabih, occasion }

/// تنبيه مستقل لورد إضافي. [payload] ما يُفتح عند لمسه (انظر main.dart).
typedef SpecialReminder = ({
  SpecialKind kind,
  DateTime at,
  String title,
  String body,
  String payload,
});

/// ما يعرضه شريط الرئيسية تحت دوائر الأوراد متى حان وقته.
typedef SpecialNow = ({
  SpecialKind kind,
  String name,
  String tag,
  String when,
  CycleWird group,
  CycleEntry entry,
});

/// بُعد تنبيه الورد الإضافي عن تنبيه ورد الصلاة قبله، ليظهر وحده.
const specialDelay = Duration(minutes: 15);

/// أقل فاصل بين تنبيهين، فلا يُطوى أحدهما تحت الآخر.
const _apart = Duration(minutes: 5);

(CycleWird, CycleEntry) _find(bool Function(CycleEntry e) test) {
  for (final w in dayCycle) {
    for (final e in w.entries) {
      if (test(e)) return (w, e);
    }
  }
  throw StateError('special entry missing');
}

final _maghrib = dayCycle.firstWhere((w) => w.key == 'maghrib');
final _tasabih = _find((e) => e.when?.untilDone == true);
final _fast = _find((e) => e.when?.fast == true);

/// سورة الكهف في وقتها، من مغرب الخميس إلى مغرب الجمعة: مجموعتها وبندها،
/// وفي غيره null.
({CycleWird group, CycleEntry entry, DateTime day})? kahfDue(
  AppState app,
  DateTime now,
) {
  final night = now.weekday == DateTime.thursday;
  if (!night && now.weekday != DateTime.friday) return null;
  final maghrib = app.times.forDay(now).prayers['maghrib']!;
  if (now.isBefore(maghrib) == night) return null;
  final e = night ? kahfNight : kahfDay;
  return (group: _find((x) => x == e).$1, entry: e, day: now);
}

CycleEntry? _mawlidOn(DateTime d) =>
    _maghrib.entries.where((e) => e.mawlid != null && e.on(d)).firstOrNull;

/// التذكير بصلاة التسابيح في ليلتها، إن لم تُصلَّ في أسبوعها.
bool _tasabihDue(AppState app, DateTime day) {
  final (w, e) = _tasabih;
  return e.on(day) &&
      !(CycleWird.doneEarlier?.call(e, day) ?? false) &&
      !(app.dayKey(day) == app.dayKey() && app.entryDone(w, e));
}

/// تنبيهات الأوراد الإضافية في [days] يومًا من [now]، بعد وقتها بما يفصلها
/// عن تنبيهات الأوراد [busy].
List<SpecialReminder> specialReminders(
  AppState app,
  DateTime now, {
  int days = 6,
  Iterable<DateTime> busy = const [],
}) {
  final r = <SpecialReminder>[], taken = [...busy];
  final p = app.prefs;

  void add(
    SpecialKind kind,
    DateTime after,
    String title,
    String body,
    String payload,
  ) {
    var at = after.add(specialDelay);
    while (taken.any((t) => t.difference(at).abs() < _apart)) {
      at = at.add(_apart);
    }
    if (!at.isAfter(now)) return;
    taken.add(at);
    r.add((kind: kind, at: at, title: title, body: body, payload: payload));
  }

  final today = dateOnly(now);
  for (var i = 0; i < days; i++) {
    final day = DateTime(today.year, today.month, today.day + i);
    final next = DateTime(day.year, day.month, day.day + 1);
    final st = app.times.forDay(day).slots;

    final m = _mawlidOn(day);
    if (p.mawlidRemind &&
        m != null &&
        !(i == 0 && app.entryDone(_maghrib, m))) {
      add(
        SpecialKind.mawlid,
        st['maghrib']!,
        'الليلة ${m.when!.tag}: ${m.label}',
        'اضغط لفتح المولد.',
        'mawlid:${m.mawlid}',
      );
    }

    if (p.kahfRemind &&
        (kahfNight.on(day) || kahfDay.on(day)) &&
        !app.entryDone(_maghrib, kahfNight, day)) {
      final night = kahfNight.on(day);
      // ليلًا بعد مهلة لأوراد المغرب، ثم ضحى الجمعة لمن لم يقرأها.
      add(
        SpecialKind.kahf,
        night ? st['maghrib']!.add(specialDelay) : st['duha']!,
        night ? 'الليلة ليلة الجمعة: سورة الكهف' : 'اليوم الجمعة: سورة الكهف',
        night
            ? 'وقت قراءتها إلى مغرب الجمعة. اضغط لفتحها.'
            : 'لم تُقرأ بعد، ووقتها إلى أذان المغرب. اضغط لفتحها.',
        'kahf',
      );
    }

    final fast = sunnahFast(next, p.hijriAdjust);
    if (p.fastRemind && fast != null && app.fastIntent(next) == null) {
      add(
        SpecialKind.fast,
        st['isha']!,
        'غدًا إن شاء الله: $fast',
        'لا تنسَ نيّة الصيام من الليل.',
        'fast',
      );
    }

    if (p.occasionRemind) {
      final h = hijriOf(next, p.hijriAdjust);
      for (final o in occasions) {
        if (o.m != h.m || o.d != h.d) continue;
        // عرفة وعاشوراء يكفي فيهما تنبيه الصيام.
        if (fast != null && p.fastRemind && !o.night) continue;
        add(
          SpecialKind.occasion,
          st[o.night ? 'maghrib' : 'isha']!,
          o.night ? 'الليلة: ${o.name}' : 'غدًا إن شاء الله: ${o.name}',
          'على تقويم أم القرى، وقد يختلف برؤية بلدك.',
          'occasions',
        );
      }
    }

    // بعد العشاء لا قبل المغرب، فما بعد العصر وقت نهي عن النافلة.
    if (p.tasabihRemind && _tasabihDue(app, day)) {
      add(
        SpecialKind.tasabih,
        st['isha']!,
        'الليلة: صلاة التسابيح',
        'لم تُصلَّ هذا الأسبوع بعد. اضغط لعرض كيفيتها.',
        'tasabih',
      );
    }
  }
  return r;
}

/// الأوراد الإضافية التي حان وقتها الآن ولم تُؤدَّ، بترتيبها:
/// المولد (من المغرب)، ثم الكهف (إلى مغرب الجمعة)، ثم التسابيح (من العشاء)، ثم صيام الغد (من العشاء إلى الفجر).
List<SpecialNow> specialsNow(AppState app, DateTime now) {
  final t = app.times.forDay(now).prayers;
  final isha = !now.isBefore(t['isha']!);
  final m = _mawlidOn(now);
  final k = kahfDue(app, now);
  final (tw, te) = _tasabih;
  final fastDay = isha
      ? DateTime(now.year, now.month, now.day + 1)
      : now.isBefore(t['fajr']!)
      ? now
      : null;
  final fast = fastDay == null || app.fastIntent(fastDay) != null
      ? null
      : sunnahFast(fastDay, app.prefs.hijriAdjust);
  return [
    if (m != null &&
        !now.isBefore(t['maghrib']!) &&
        !app.entryDone(_maghrib, m))
      (
        kind: SpecialKind.mawlid,
        name: m.label,
        tag: m.when!.tag,
        when: 'الليلة',
        group: _maghrib,
        entry: m,
      ),
    if (k != null && !app.entryDone(k.group, k.entry, k.day))
      (
        kind: SpecialKind.kahf,
        name: k.entry.label,
        tag: k.entry.when!.tag,
        when: k.entry == kahfNight ? 'الليلة' : 'اليوم',
        group: k.group,
        entry: k.entry,
      ),
    if (isha && _tasabihDue(app, now))
      (
        kind: SpecialKind.tasabih,
        name: te.label,
        tag: te.when!.tag,
        when: 'الليلة',
        group: tw,
        entry: te,
      ),
    if (fast != null)
      (
        kind: SpecialKind.fast,
        name: fast,
        tag: '',
        when: isha ? 'غدًا' : 'اليوم',
        group: _fast.$1,
        entry: _fast.$2,
      ),
  ];
}
