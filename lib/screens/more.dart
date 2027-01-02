import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../services/notifications.dart';
import '../services/times.dart';
import '../services/update.dart';
import '../state/app_state.dart';
import '../state/prefs.dart';
import '../ui/line_icon.dart';
import '../ui/theme.dart';
import 'awrad.dart';
import 'calc_method.dart';
import 'location_setup.dart';
import 'media.dart';

/// صفحة سياسة الخصوصية المنشورة (من مجلد docs عبر GitHub Pages).
/// المتجران يشترطان رابطها داخل التطبيق.
const privacyUrl = 'https://tohami456.github.io/Uns-app/privacy/';

void push(BuildContext context, Widget w) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

/// صفحة بشريط علوي لشاشة لا تحمل شريطها.
class BarePage extends StatelessWidget {
  final String title;
  final Widget child;
  const BarePage(this.title, this.child, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: child,
  );
}

// ---------------- التنبيهات ----------------

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return Scaffold(
      appBar: AppBar(title: const Text('مواعيد الأوراد والتنبيه')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (kIsWeb)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'لا تصل تنبيهات في نسخة الويب. المواعيد هنا تحدد الورد الذي يظهر لك في الرئيسية.',
                  style: TextStyle(color: c.danger),
                ),
              ),
            ),
          if (!kIsWeb)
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
          const SecTitle('مواعيد الأوراد'),
          const WirdTimesCard(),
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

/// مواعيد الأوراد بالنسبة إلى مواقيت الصلاة، وتُضبط مع تنبيهاتها في صفحة واحدة.
class WirdTimesCard extends StatelessWidget {
  const WirdTimesCard({super.key});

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
          if (label.isNotEmpty) ...[
            Text(label, style: TextStyle(color: c.muted, fontSize: 13)),
            const SizedBox(height: 6),
          ],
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

    // جرس التنبيه: يُختار له «نغمة أُنْس» أو «اهتزاز فقط» أو الإيقاف.
    Widget bell(List<String> slots) {
      final on = slots.any((k) => p.reminders[k]!.on);
      final mode = on ? p.soundOf(slots.first) : 'off';
      final (IconData icon, String tip) = switch (mode) {
        'off' => (Icons.notifications_off_outlined, 'التنبيه متوقف'),
        Prefs.soundVibrate => (Icons.vibration, 'اهتزاز فقط'),
        _ => (Icons.notifications_active, 'نغمة أُنْس'),
      };
      PopupMenuItem<String> item(String v, IconData i, String label) =>
          PopupMenuItem(
            value: v,
            child: Row(
              children: [
                Icon(i, size: 20, color: v == mode ? c.gold : c.muted),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: v == mode ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          );
      return PopupMenuButton<String>(
        key: Key('bell-${slots.first}'),
        tooltip: tip,
        icon: Icon(icon, color: on ? c.gold : c.muted),
        onSelected: (v) => app.updatePrefs((p) {
          for (final k in slots) {
            p.reminders[k] = (on: v != 'off', before: 0);
            if (v != 'off') p.reminderSound[k] = v;
          }
        }, reschedule: true),
        itemBuilder: (_) => [
          item(Prefs.soundUns, Icons.notifications_active, 'نغمة أُنْس'),
          item(Prefs.soundVibrate, Icons.vibration, 'اهتزاز فقط'),
          item('off', Icons.notifications_off_outlined, 'إيقاف التنبيه'),
        ],
      );
    }

    Widget offset(
      String key,
      String label, {
      List<String>? slots,
      int min = 0,
      int max = 180,
      int step = 5,
    }) {
      final v = p.offsets[key]!;
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            if (slots != null) bell(slots) else const SizedBox(width: 40),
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

    // ورد إضافي ليس يوميًّا: جرسه تشغيل أو إيقاف.
    Widget extra(
      String key,
      String label,
      bool on,
      void Function(Prefs p, bool v) set,
    ) => Row(
      children: [
        IconButton(
          key: Key('bell-$key'),
          tooltip: on ? 'إيقاف التنبيه' : 'تفعيل التنبيه',
          visualDensity: VisualDensity.compact,
          onPressed: () =>
              app.updatePrefs((p) => set(p, !on), reschedule: true),
          icon: Icon(
            on ? Icons.notifications_active : Icons.notifications_off_outlined,
            color: on ? c.gold : c.muted,
          ),
        ),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            offset(
              'after_prayer',
              'أوراد الظهر والعصر والمغرب والعشاء بعد الأذان',
              slots: ['dhuhr', 'asr', 'maghrib', 'isha'],
              max: 60,
            ),
            offset(
              'qabl_subh',
              'ما قبل صلاة الصبح بعد أذان الفجر',
              slots: ['qabl_subh'],
              max: 60,
            ),
            offset(
              'subh',
              'أوراد الصبح بعد أذان الفجر',
              slots: ['subh'],
              max: 90,
            ),
            offset(
              'sabah',
              'أوراد الصباح بعد أذان الفجر وقبل الشروق',
              slots: ['sabah'],
              max: 90,
            ),
            offset('ishraq', 'الإشراق بعد الشروق', slots: ['ishraq'], max: 60),
            offset(
              'duha',
              'الضحى بعد الشروق',
              slots: ['duha'],
              min: 20,
              max: 300,
              step: 10,
            ),
            offset('ghurub', 'الغروب قبل المغرب', slots: ['ghurub'], max: 120),
            offset(
              'bayn',
              'ما بين العشائين بعد أذان المغرب',
              slots: ['bayn'],
              min: 15,
              max: 90,
            ),
            offset(
              'nabi',
              'تنبيه الصلاة على النبي ﷺ بعد أذان العشاء',
              slots: ['nabi'],
              min: 15,
              max: 240,
              step: 15,
            ),
            const Divider(),
            Row(
              children: [
                bell(['sahar']),
                Text('السَّحَر', style: TextStyle(color: c.muted, fontSize: 13)),
              ],
            ),
            seg(
              '',
              [
                ('last_third', 'أول الثلث الأخير من الليل'),
                ('before_fajr', 'قبل الفجر بمدة'),
              ],
              p.saharMode,
              (v) => app.updatePrefs((p) => p.saharMode = v, reschedule: true),
            ),
            if (p.saharMode == 'before_fajr')
              offset(
                'sahar_before_fajr',
                'السَّحَر قبل الفجر',
                min: 15,
                max: 240,
                step: 15,
              ),
            const Divider(),
            Text(
              'الأوراد الإضافية والمناسبات',
              style: TextStyle(color: c.muted, fontSize: 13),
            ),
            const SizedBox(height: 4),
            extra(
              'mawlid',
              'المولد: بعد المغرب ليلة الجمعة وليلة الاثنين',
              p.mawlidRemind,
              (p, v) => p.mawlidRemind = v,
            ),
            extra(
              'kahf',
              'سورة الكهف: ليلة الجمعة، وضحى الجمعة إن لم تُقرأ',
              p.kahfRemind,
              (p, v) => p.kahfRemind = v,
            ),
            extra(
              'fast',
              'الصيام المستحب: بعد عشاء الليلة السابقة',
              p.fastRemind,
              (p, v) => p.fastRemind = v,
            ),
            extra(
              'tasabih',
              'صلاة التسابيح: بعد عشاء الخميس إن لم تُصلَّ',
              p.tasabihRemind,
              (p, v) => p.tasabihRemind = v,
            ),
            extra(
              'occasion',
              'المناسبات: في الليلة السابقة',
              p.occasionRemind,
              (p, v) => p.occasionRemind = v,
            ),
          ],
        ),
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

    return Scaffold(
      body: Column(
        children: [
          const GreenHeader(
            title: 'الإعدادات',
            subtitle: 'الموقع والمواقيت والتنبيه والمظهر',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
                          decoration: const InputDecoration(
                            labelText: 'المدينة',
                          ),
                          hint: Text(p.placeName),
                          items: [
                            for (final x in cities)
                              DropdownMenuItem(
                                value: x.id,
                                child: Text(x.name),
                              ),
                          ],
                          onChanged: (id) {
                            final x = cities.firstWhere((e) => e.id == id);
                            app.updatePrefs(
                              (p) => useCity(p, x),
                              reschedule: true,
                            );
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
                        const CalcMethodTile(),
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
                                    : (d > 0
                                          ? '+${app.num(d)}'
                                          : '−${app.num(-d)}'),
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
                IconRow(
                  icon: Ic.bell,
                  title: 'مواعيد الأوراد والتنبيه',
                  subtitle: 'متى يُقرأ كل وِرد، ومتى يُنبَّه له',
                  onTap: () => push(context, const RemindersScreen()),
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
                          [
                            ('auto', 'تلقائي'),
                            ('light', 'نهاري'),
                            ('dark', 'ليلي'),
                          ],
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
                          title: const Text(
                            'الانتقال التلقائي إلى الذكر التالي',
                          ),
                          value: p.autoAdvance,
                          onChanged: (v) =>
                              app.updatePrefs((p) => p.autoAdvance = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('الاهتزاز عند العدّ'),
                          value: p.vibrate,
                          onChanged: (v) =>
                              app.updatePrefs((p) => p.vibrate = v),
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
                const SizedBox(height: 18),
                const SecTitle('عن التطبيق'),
                IconRow(
                  icon: Ic.heart,
                  title: 'عن أُنْس',
                  subtitle: 'مقدمة الشيخ والتعريف بالتطبيق',
                  onTap: () => push(context, const AboutScreen()),
                ),
                const SizedBox(height: 8),
                IconRow(
                  icon: Ic.shield,
                  title: 'سياسة الخصوصية',
                  subtitle: 'ما يستخدمه التطبيق من بياناتك',
                  onTap: () => openExternal(context, privacyUrl),
                ),
                const SizedBox(height: 8),
                const _VersionCard(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _useGps(BuildContext context, AppState app) async {
    final m = ScaffoldMessenger.of(context);
    m.showSnackBar(const SnackBar(content: Text('جارٍ تحديد موقعك…')));
    final r = await app.locate();
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(content: Text(locateMessage(r))));
  }
}

/// رقم النسخة المثبّتة، وزرّ للتحقق من وجود تحديث.
class _VersionCard extends StatelessWidget {
  const _VersionCard();
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FutureBuilder<AppVersion>(
              future: AppVersion.current(),
              builder: (context, snap) {
                final v = snap.data;
                return Row(
                  children: [
                    const Expanded(
                      child: Text('رقم النسخة', style: TextStyle(fontSize: 14)),
                    ),
                    if (v != null && v.name.isNotEmpty)
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: v.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: c.greenText,
                                fontSize: 15,
                              ),
                            ),
                            if (v.build > 0)
                              TextSpan(
                                text: '  (بناء ${app.num(v.build)})',
                                style: TextStyle(color: c.muted, fontSize: 13),
                              ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
            if (UpdateService.hasDownload) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => UpdateService.checkManually(context),
                icon: const Icon(Icons.refresh_rounded, size: 20),
                label: const Text('التحقق من التحديثات'),
              ),
            ],
          ],
        ),
      ),
    );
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
    final fs = fontSteps[app.prefs.fontStep.clamp(0, 4)];
    final style = TextStyle(
      fontFamily: fText,
      fontSize: fs,
      height: 2.0,
      color: c.reading,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('عن أُنْس')),
      body: Stack(
        children: [
          // صورة مائية ثابتة خلف النص: لا تتحرك مع التمرير.
          Positioned.fill(
            child: IgnorePointer(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Opacity(
                  key: const Key('about-watermark'),
                  opacity: .10,
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.matrix(<double>[
                      .30, .59, .11, 0, 0, //
                      .30, .59, .11, 0, 0,
                      .30, .59, .11, 0, 0,
                      0, 0, 0, 1, 0,
                    ]),
                    child: Image.asset(
                      'assets/images/sheikhs.png',
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                      alignment: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
            ),
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
            children: [
              ArchHeader(
                over: b.tariqa,
                title: 'أُنْس',
                under: 'وقف لروح الشهيد الطبيب عثمان الشيخ الفاتح الحبر',
              ),
              const SizedBox(height: 16),
              for (final para in app.aboutBody.split(RegExp(r'\n\s*\n')))
                if (para.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      para.trim(),
                      textAlign: TextAlign.justify,
                      style: style,
                    ),
                  ),
              const SizedBox(height: 8),
              Text(
                app.aboutSheikh,
                textAlign: TextAlign.end,
                style: TextStyle(color: c.gold, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
