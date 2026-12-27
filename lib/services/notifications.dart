import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/day_cycle.dart';
import '../data/specials.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../state/prefs.dart';

/// تنبيه ينتظر الجدولة.
typedef _Pending = ({
  int id,
  DateTime at,
  NotificationDetails details,
  String title,
  String body,
  String payload,
});

/// تنبيهات الأوراد المحلية: تُجدول للأيام القادمة عند فتح التطبيق وعند تغيير الإعدادات.
class Notifications {
  Notifications._();
  static final instance = Notifications._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// عدد الأيام التي تُجدول مسبقًا.
  static const days = 6;

  /// iOS يحتفظ بـ ٦٤ تنبيهًا معلّقًا على الأكثر ويُسقط ما زاد.
  static const iosLimit = 64;

  /// ما يُجدول في iOS ضمن حدّه: تنبيهات المهام أولًا (حددها المستخدم بنفسه)،
  /// ثم الأقرب فالأقرب من الأوراد والصيام؛ والباقي يُجدول عند فتح التطبيق.
  static List<T> fitIos<T>(
    List<T> tasks,
    List<T> others,
    DateTime Function(T) at,
  ) {
    final near = [...others]..sort((a, b) => at(a).compareTo(at(b)));
    return [...tasks, ...near].take(iosLimit).toList();
  }

  void Function(String slot)? onOpenSlot;

  Future<void> init() async {
    if (kIsWeb || _ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {}
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (r) {
        final p = r.payload;
        if (p != null) onOpenSlot?.call(p);
      },
    );
    _ready = true;
    final a = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    for (final id in _oldChannels) {
      try {
        await a?.deleteNotificationChannel(channelId: id);
      } catch (_) {}
    }
  }

  /// إن فُتح التطبيق المغلق بلمس تنبيه، فافتح ما يخصه.
  Future<void> openLaunch() async {
    if (kIsWeb) return;
    try {
      await init();
      final d = await _plugin.getNotificationAppLaunchDetails();
      final p = d?.notificationResponse?.payload;
      if (d?.didNotificationLaunchApp == true && p != null) onOpenSlot?.call(p);
    } catch (e) {
      debugPrint('launch details failed: $e');
    }
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await init();
    final a = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (a != null) {
      final ok = await a.requestNotificationsPermission() ?? false;
      await a.requestExactAlarmsPermission();
      return ok;
    }
    final i = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (i != null) {
      return await i.requestPermissions(
            alert: true,
            sound: true,
            badge: false,
          ) ??
          false;
    }
    return false;
  }

  // في أندرويد يثبت صوت القناة بعد إنشائها، فلكل خيار قناة خاصة به.
  // القنوات تحترم وضع الصامت وعدم الإزعاج (لا تتجاوزهما).
  static const _uns = RawResourceAndroidNotificationSound('uns_bell');
  static const _unsIos = DarwinNotificationDetails(sound: 'uns_bell.caf');

  /// تنبيه الورد بنغمة أُنْس الهادئة.
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'awrad_uns',
      'تذكير الأوراد: نغمة أُنْس',
      channelDescription: 'تنبيه عند موعد الورد بنغمة أُنْس الهادئة',
      importance: Importance.high,
      priority: Priority.high,
      sound: _uns,
    ),
    iOS: _unsIos,
  );

  /// تنبيه الورد بالاهتزاز فقط، بلا صوت.
  static final _vibrateDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'awrad_vibrate',
      'تذكير الأوراد: اهتزاز فقط',
      channelDescription: 'تنبيه عند موعد الورد بالاهتزاز دون صوت',
      importance: Importance.high,
      priority: Priority.high,
      playSound: false,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 400, 250, 400]),
    ),
    // في iOS لا اهتزاز بلا صوت، فنرسل صوتًا صامتًا ليهتز الجوال وحده.
    iOS: const DarwinNotificationDetails(sound: 'uns_silent.caf'),
  );

  static NotificationDetails _forSlot(AppState app, String slot) =>
      app.prefs.soundOf(slot) == Prefs.soundVibrate
      ? _vibrateDetails
      : _details;

  static const _taskDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'tasks_uns',
      'تنبيه المهام',
      channelDescription: 'تنبيه عند موعد المهمة أو قبله',
      importance: Importance.high,
      priority: Priority.high,
      sound: _uns,
    ),
    iOS: _unsIos,
  );

  /// قنوات النسخ السابقة (بصوت النظام) تُحذف حتى لا تبقى في إعدادات الجهاز.
  static const _oldChannels = ['awrad', 'tasks'];

  /// أرقام تنبيهات المهام تبدأ من هنا، فلا تتداخل مع أرقام الأوراد (١…).
  static const taskIdBase = 100000;

  /// أرقام تنبيهات الأوراد الإضافية والمناسبات.
  static const specialIdBase = 200000;

  Future<void> reschedule(AppState app) async {
    if (kIsWeb) return;
    await init();
    await _plugin.cancelAll();
    final awrad = <_Pending>[], tasks = <_Pending>[];
    final now = DateTime.now();
    var id = 1;
    for (var d = 0; d < days; d++) {
      final day = dateOnly(now).add(Duration(days: d));
      final st = app.times.forDay(day).slots;
      for (final slot in slotOrder) {
        final r = app.prefs.reminders[slot];
        if (r == null || !r.on) continue;
        // الصلاة على النبي ﷺ: لا تنبيه إن قُرئت اليوم.
        if (slot == 'nabi' && d == 0 && app.cyclePct(groupOfSlot(slot)!) >= 1) {
          continue;
        }
        final at = st[slot]!;
        if (!at.isAfter(now)) continue;
        final name = app.book.slotName(slot);
        awrad.add((
          id: id++,
          at: at,
          details: _forSlot(app, slot),
          title: slot == 'nabi'
              ? 'لم تُقرأ الصلاة على النبي ﷺ بعد'
              : 'حان وِرد $name',
          body: slotHint[slot] ?? '',
          payload: slot,
        ));
      }
    }
    // الأوراد الإضافية (المولد والصيام والتسابيح) والمناسبات: لكل منها تنبيه مستقل.
    var sid = specialIdBase;
    for (final r in specialReminders(
      app,
      now,
      days: days,
      busy: [for (final n in awrad) n.at],
    )) {
      awrad.add((
        id: sid++,
        at: r.at,
        details: _details,
        title: r.title,
        body: r.body,
        payload: r.payload,
      ));
    }
    var tid = taskIdBase;
    for (final t in app.tasks.upcomingReminders(now)) {
      tasks.add((
        id: tid++,
        at: t.remindAt!,
        details: _taskDetails,
        title: t.remind == 0
            ? 'حان موعد المهمة'
            : 'بعد ${app.num(t.remind!)} دقيقة',
        body: t.title,
        payload: 'task',
      ));
    }
    final all = defaultTargetPlatform == TargetPlatform.iOS
        ? fitIos(tasks, awrad, (n) => n.at)
        : [...awrad, ...tasks];
    for (final n in all) {
      await _plugin.zonedSchedule(
        id: n.id,
        scheduledDate: tz.TZDateTime.from(n.at, tz.local),
        notificationDetails: n.details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: n.title,
        body: n.body,
        payload: n.payload,
      );
    }
  }

  Future<void> test(AppState app, String slot) async {
    if (kIsWeb) return;
    await init();
    await _plugin.show(
      id: 999,
      title: 'حان وِرد ${app.book.slotName(slot)}',
      body: slotHint[slot] ?? '',
      notificationDetails: _forSlot(app, slot),
      payload: slot,
    );
  }
}
