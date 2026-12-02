import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../services/notifications.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';
import 'diwan.dart';

void push(BuildContext context, Widget w) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final items = <(IconData, String, String, Widget)>[
      (
        Icons.auto_stories_outlined,
        'الديوان',
        'رشفات المدام: بحث بالقصيدة أو البيت',
        const DiwanScreen(),
      ),
      (
        Icons.blur_circular,
        'السُّبحة',
        'عدّاد حرّ للتسبيح مع هدف واهتزاز',
        const SebhaScreen(),
      ),
      (
        Icons.notifications_outlined,
        'التنبيهات',
        'تنبيه لكل وِرد عند الموعد أو قبله',
        const RemindersScreen(),
      ),
      (
        Icons.tune,
        'الإعدادات',
        'المدينة والحساب والمظهر ومواعيد الأوراد',
        const SettingsScreen(),
      ),
      (
        Icons.headphones_outlined,
        'القرآن والصوتيات',
        'قريبًا: تلاوات وصوتيات إسلامية',
        const SoonScreen(),
      ),
      (
        Icons.info_outline,
        'عن أُنْس',
        'الكتاب والطريقة والوقف',
        const AboutScreen(),
      ),
    ];
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text(
            'المزيد',
            style: TextStyle(fontFamily: fDisplay, fontSize: 30, color: c.ink),
          ),
          const SizedBox(height: 10),
          for (final it in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: c.goldSoft,
                    foregroundColor: c.green,
                    child: Icon(it.$1),
                  ),
                  title: Text(
                    it.$2,
                    style: const TextStyle(
                      fontFamily: fText,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    it.$3,
                    style: TextStyle(color: c.muted, fontSize: 12),
                  ),
                  trailing: Icon(Icons.chevron_left, color: c.muted),
                  onTap: () => push(context, it.$4),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------- السبحة ----------------

const sebhaPhrases = [
  'سُبْحَانَ اللَّهِ',
  'الْحَمْدُ لِلَّهِ',
  'اللَّهُ أَكْبَرُ',
  'لَا إِلَٰهَ إِلَّا اللَّهُ',
  'أَسْتَغْفِرُ اللَّهَ',
  'اللَّهُمَّ صَلِّ عَلَى سَيِّدِنَا مُحَمَّدٍ',
];

class SebhaScreen extends StatelessWidget {
  const SebhaScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final s = app.sebha;
    final p = s.target == 0 ? 0.0 : (s.count % s.target) / s.target;
    final hit = s.target > 0 && s.count > 0 && s.count % s.target == 0;
    return Scaffold(
      appBar: AppBar(title: const Text('السُّبحة'), backgroundColor: c.bg),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < sebhaPhrases.length; i++)
                ChoiceChip(
                  label: Text(
                    sebhaPhrases[i],
                    style: const TextStyle(fontFamily: fText, fontSize: 15),
                  ),
                  selected: s.phrase == i,
                  showCheckmark: false,
                  selectedColor: c.goldSoft,
                  onSelected: (_) {
                    s.phrase = i;
                    s.count = 0;
                    app.saveSebha();
                  },
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            sebhaPhrases[s.phrase],
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: fText,
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: c.green,
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: GestureDetector(
              onTap: () {
                s.count++;
                s.total++;
                app.saveSebha();
                if (app.prefs.vibrate) {
                  (s.target > 0 && s.count % s.target == 0)
                      ? HapticFeedback.heavyImpact()
                      : HapticFeedback.selectionClick();
                }
              },
              child: Ring(
                value: hit ? 1 : p,
                size: 250,
                child: Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-.3, -.4),
                      colors: [
                        Color.lerp(c.green, Colors.white, .25)!,
                        c.green,
                      ],
                    ),
                    boxShadow: const [
                      BoxShadow(
                        blurRadius: 30,
                        offset: Offset(0, 14),
                        color: Color(0x55000000),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    app.num(s.count),
                    style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.w600,
                      color: c.greenInk,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('الهدف: '),
              for (final t in [33, 100, 1000, 0])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChoiceChip(
                    label: Text(t == 0 ? 'مفتوح' : app.num(t)),
                    selected: s.target == t,
                    showCheckmark: false,
                    selectedColor: c.goldSoft,
                    onSelected: (_) {
                      s.target = t;
                      s.count = 0;
                      app.saveSebha();
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'المجموع: ${app.num(s.total)}',
                style: TextStyle(color: c.muted),
              ),
              const SizedBox(width: 16),
              TextButton.icon(
                onPressed: () {
                  s.count = 0;
                  app.saveSebha();
                },
                icon: const Icon(Icons.replay),
                label: const Text('تصفير'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------- التنبيهات ----------------

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final st = app.times.forDay(DateTime.now()).slots;
    return Scaffold(
      appBar: AppBar(title: const Text('التنبيهات'), backgroundColor: c.bg),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (kIsWeb)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'التنبيهات تعمل في تطبيق الجوال فقط، وهذه نسخة الويب للتجربة.',
                  style: TextStyle(color: c.danger),
                ),
              ),
            ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: c.green),
            onPressed: () async {
              final ok = await Notifications.instance.requestPermission();
              await app.rescheduleReminders();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'تم تفعيل التنبيهات وجدولتها لستة أيام'
                          : 'لم يُسمح بالتنبيهات من إعدادات الجهاز',
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('السماح بالتنبيهات وجدولتها'),
          ),
          const SizedBox(height: 12),
          for (final k in slotOrder)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'وِرد ${app.book.slotName(k)}',
                                  style: const TextStyle(
                                    fontFamily: fText,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${slotHint[k]} · ${app.fmtTime(st[k]!)}',
                                  style: TextStyle(
                                    color: c.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: app.prefs.reminders[k]!.on,
                            onChanged: (v) => app.updatePrefs(
                              (p) => p.reminders[k] = (
                                on: v,
                                before: p.reminders[k]!.before,
                              ),
                              reschedule: true,
                            ),
                          ),
                        ],
                      ),
                      if (app.prefs.reminders[k]!.on)
                        Wrap(
                          spacing: 6,
                          children: [
                            for (final b in [0, 5, 10, 15, 30])
                              ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  b == 0 ? 'عند الموعد' : 'قبل ${app.num(b)} د',
                                ),
                                selected: app.prefs.reminders[k]!.before == b,
                                showCheckmark: false,
                                selectedColor: c.goldSoft,
                                onSelected: (_) => app.updatePrefs(
                                  (p) => p.reminders[k] = (on: true, before: b),
                                  reschedule: true,
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          if (!kIsWeb)
            TextButton(
              onPressed: () => Notifications.instance.test(
                app,
                app.times.currentSlot(DateTime.now()),
              ),
              child: const Text('جرّب تنبيهًا الآن'),
            ),
        ],
      ),
    );
  }
}

// ---------------- الإعدادات ----------------

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final p = app.prefs;

    Widget seg<T>(
      String label,
      List<(T, String)> opts,
      T value,
      void Function(T) on,
    ) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: c.muted, fontSize: 13)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final o in opts)
                ChoiceChip(
                  label: Text(o.$2),
                  selected: o.$1 == value,
                  showCheckmark: false,
                  selectedColor: c.goldSoft,
                  onSelected: (_) => on(o.$1),
                ),
            ],
          ),
        ],
      ),
    );

    Widget offset(
      String key,
      String label, {
      int min = 0,
      int max = 180,
      int step = 5,
    }) {
      final v = p.offsets[key]!;
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
            IconButton(
              onPressed: v - step < min
                  ? null
                  : () => app.updatePrefs(
                      (p) => p.offsets[key] = v - step,
                      reschedule: true,
                    ),
              icon: const Icon(Icons.remove_circle_outline),
            ),
            SizedBox(
              width: 56,
              child: Text('${app.num(v)} د', textAlign: TextAlign.center),
            ),
            IconButton(
              onPressed: v + step > max
                  ? null
                  : () => app.updatePrefs(
                      (p) => p.offsets[key] = v + step,
                      reschedule: true,
                    ),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات'), backgroundColor: c.bg),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SecTitle('الموقع'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: cities.any((x) => x.id == p.cityId)
                        ? p.cityId
                        : null,
                    decoration: const InputDecoration(labelText: 'المدينة'),
                    hint: Text(p.placeName),
                    items: [
                      for (final x in cities)
                        DropdownMenuItem(value: x.id, child: Text(x.name)),
                    ],
                    onChanged: (id) {
                      final x = cities.firstWhere((e) => e.id == id);
                      app.updatePrefs((p) {
                        p.cityId = x.id;
                        p.lat = x.lat;
                        p.lng = x.lng;
                        p.placeName = x.name;
                      }, reschedule: true);
                    },
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => _useGps(context, app),
                    icon: const Icon(Icons.my_location),
                    label: const Text('استخدم موقعي الحالي'),
                  ),
                ],
              ),
            ),
          ),
          const SecTitle('حساب المواقيت'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  seg(
                    'طريقة الحساب',
                    [for (final e in methods.entries) (e.key, e.value)],
                    p.method,
                    (v) =>
                        app.updatePrefs((p) => p.method = v, reschedule: true),
                  ),
                  seg(
                    'العصر',
                    [
                      (false, 'الجمهور (الظل مثله)'),
                      (true, 'الحنفي (الظل مثلاه)'),
                    ],
                    p.hanafiAsr,
                    (v) => app.updatePrefs(
                      (p) => p.hanafiAsr = v,
                      reschedule: true,
                    ),
                  ),
                  seg(
                    'تعديل التاريخ الهجري',
                    [
                      for (final d in [-2, -1, 0, 1, 2])
                        (
                          d,
                          d == 0
                              ? 'بلا'
                              : (d > 0 ? '+${app.num(d)}' : '−${app.num(-d)}'),
                        ),
                    ],
                    p.hijriAdjust,
                    (v) => app.updatePrefs((p) => p.hijriAdjust = v),
                  ),
                ],
              ),
            ),
          ),
          const SecTitle('مواعيد الأوراد'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'هذه تقديرات حتى تُعتمد، فاضبطها بما يوافق عمل المسيد.',
                    style: TextStyle(color: c.gold, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  offset(
                    'after_prayer',
                    'أوراد الظهر والعصر والمغرب والعشاء بعد الأذان',
                    max: 60,
                  ),
                  offset(
                    'qabl_subh',
                    'ما قبل صلاة الصبح بعد أذان الفجر',
                    max: 60,
                  ),
                  offset('subh', 'أوراد الصبح بعد أذان الفجر', max: 90),
                  offset('ishraq', 'الإشراق بعد الشروق', max: 60),
                  offset(
                    'duha',
                    'الضحى بعد الشروق',
                    min: 20,
                    max: 300,
                    step: 10,
                  ),
                  offset('ghurub', 'الغروب قبل المغرب', max: 120),
                  const Divider(),
                  seg(
                    'السحر',
                    [
                      ('last_third', 'أول الثلث الأخير من الليل'),
                      ('before_fajr', 'قبل الفجر بمدة'),
                    ],
                    p.saharMode,
                    (v) => app.updatePrefs(
                      (p) => p.saharMode = v,
                      reschedule: true,
                    ),
                  ),
                  if (p.saharMode == 'before_fajr')
                    offset(
                      'sahar_before_fajr',
                      'السحر قبل الفجر',
                      min: 15,
                      max: 240,
                      step: 15,
                    ),
                ],
              ),
            ),
          ),
          const SecTitle('القراءة والمظهر'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  seg(
                    'المظهر',
                    [('auto', 'تلقائي'), ('light', 'نهاري'), ('dark', 'ليلي')],
                    p.theme,
                    (v) => app.updatePrefs((p) => p.theme = v),
                  ),
                  seg(
                    'حجم الخط',
                    [
                      for (var i = 0; i < 5; i++)
                        (i, ['ص', 'م', 'ك', 'أكبر', 'الأكبر'][i]),
                    ],
                    p.fontStep,
                    (v) => app.updatePrefs((p) => p.fontStep = v),
                  ),
                  seg(
                    'الأرقام',
                    [(false, '123'), (true, '١٢٣')],
                    p.arabicDigits,
                    (v) => app.updatePrefs((p) => p.arabicDigits = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('الانتقال التلقائي إلى الذكر التالي'),
                    value: p.autoAdvance,
                    onChanged: (v) => app.updatePrefs((p) => p.autoAdvance = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('الاهتزاز عند العدّ'),
                    value: p.vibrate,
                    onChanged: (v) => app.updatePrefs((p) => p.vibrate = v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: c.danger),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('إعادة تعيين أوراد اليوم؟'),
                  content: const Text(
                    'سيُمسح العدّ والإتمام لأوراد اليوم فقط.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('إلغاء'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('نعم، امسح'),
                    ),
                  ],
                ),
              );
              if (ok == true) app.resetToday();
            },
            child: const Text('إعادة تعيين أوراد اليوم'),
          ),
        ],
      ),
    );
  }

  Future<void> _useGps(BuildContext context, AppState app) async {
    final m = ScaffoldMessenger.of(context);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        m.showSnackBar(
          const SnackBar(content: Text('لم يُسمح بالوصول إلى الموقع')),
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
        ),
      );
      app.updatePrefs((p) {
        p.cityId = 'gps';
        p.lat = pos.latitude;
        p.lng = pos.longitude;
        p.placeName = 'موقعي الحالي';
      }, reschedule: true);
      m.showSnackBar(
        const SnackBar(content: Text('حُدّثت المواقيت على موقعك')),
      );
    } catch (_) {
      m.showSnackBar(const SnackBar(content: Text('تعذّر تحديد الموقع')));
    }
  }
}

// ---------------- عن التطبيق ----------------

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final b = app.book;
    return Scaffold(
      appBar: AppBar(title: const Text('عن أُنْس'), backgroundColor: c.bg),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ArchHeader(over: b.tariqa, title: b.title, under: b.editor),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'أُنْس رفيقك في أوراد الطريقة: يذكّرك بكل ورد في وقته، ويعدّ معك ما يُكرَّر، '
                'ويعرض مواقيت الصلاة والتقويم الهجري.\n\n${b.waqf}',
                style: const TextStyle(
                  fontFamily: fText,
                  fontSize: 18,
                  height: 1.9,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SoonScreen extends StatelessWidget {
  const SoonScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      appBar: AppBar(
        title: const Text('القرآن والصوتيات'),
        backgroundColor: c.bg,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'قريبًا: تلاوات القرآن الكريم، وتسجيلات الأوراد والمدائح، والاستماع دون اتصال.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: fText,
              fontSize: 20,
              color: c.muted,
              height: 1.8,
            ),
          ),
        ),
      ),
    );
  }
}
