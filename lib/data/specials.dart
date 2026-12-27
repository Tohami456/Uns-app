import '../services/times.dart';
import '../state/app_state.dart';
import 'day_cycle.dart';
import 'fasting.dart';

/// الأوراد الإضافية التي لا تأتي كل يوم: المولد والصيام المستحب وصلاة التسابيح،
/// ومعها المناسبات السنوية. منها تنبيهاتها المستقلة وشريطها في أعلى الرئيسية.
enum SpecialKind { mawlid, fast, tasabih, occasion }

/// تنبيه مستقل لورد إضافي. [payload] ما يُفتح عند لمسه (انظر main.dart).
typedef SpecialReminder = ({
  SpecialKind kind,
  DateTime at,
  String title,
  String body,
  String payload,
});

/// ما يعرضه شريط الرئيسية بدل المناسبة القادمة متى حان وقته.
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

/// أيام التذكير بصلاة التسابيح: أول أسبوعها (السبت) وآخره (الخميس) إن لم تُصلَّ.
const _tasabihDays = {DateTime.saturday, DateTime.thursday};

CycleEntry? _mawlidOn(DateTime d) =>
    _maghrib.entries.where((e) => e.mawlid != null && e.on(d)).firstOrNull;

bool _tasabihDue(AppState app, DateTime day) {
  final (w, e) = _tasabih;
  return _tasabihDays.contains(day.weekday) &&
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

    final fast = sunnahFast(next, p.hijriAdjust);
    if (p.fastRemind && fast != null) {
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
        day.weekday == DateTime.saturday
            ? 'صلاة التسابيح هذا الأسبوع'
            : 'لم تُصلِّ التسابيح هذا الأسبوع بعد',
        'اضغط لعرض كيفيتها.',
        'tasabih',
      );
    }
  }
  return r;
}

/// الورد الإضافي الذي حان وقته الآن ولم يُؤدَّ، أو null فيبقى الشريط للمناسبة القادمة.
/// إن اجتمع أكثر من ورد: المولد (وقته الليلة)، ثم التسابيح، ثم صيام الغد.
SpecialNow? specialNow(AppState app, DateTime now) {
  final t = app.times.forDay(now).prayers;
  final m = _mawlidOn(now);
  if (m != null &&
      !now.isBefore(t['maghrib']!) &&
      !app.entryDone(_maghrib, m)) {
    return (
      kind: SpecialKind.mawlid,
      name: m.label,
      tag: m.when!.tag,
      when: 'الليلة',
      group: _maghrib,
      entry: m,
    );
  }
  final isha = !now.isBefore(t['isha']!);
  if (isha && _tasabihDue(app, now)) {
    final (w, e) = _tasabih;
    return (
      kind: SpecialKind.tasabih,
      name: e.label,
      tag: e.when!.tag,
      when: 'الليلة',
      group: w,
      entry: e,
    );
  }
  // نيّة الصيام من عشاء الليلة السابقة إلى الفجر.
  final fastDay = isha
      ? DateTime(now.year, now.month, now.day + 1)
      : now.isBefore(t['fajr']!)
      ? now
      : null;
  final fast = fastDay == null
      ? null
      : sunnahFast(fastDay, app.prefs.hijriAdjust);
  if (fast == null) return null;
  return (
    kind: SpecialKind.fast,
    name: fast,
    tag: '',
    when: isha ? 'غدًا' : 'اليوم',
    group: _fast.$1,
    entry: _fast.$2,
  );
}
