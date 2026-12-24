// فحص نسخة iOS على المحاكي: يشغّل التطبيق كما هو، يتنقل بين صفحاته، ويكتب
// تقريرًا بما عمل من خصائص الجهاز. يشغّله tool/ios_check.sh ولا يدخل في التطبيق.
// ignore_for_file: avoid_print
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ons/data/day_cycle.dart';
import 'package:ons/main.dart' as ons;
import 'package:ons/screens/calendar.dart';
import 'package:ons/screens/more.dart';
import 'package:ons/screens/muhasaba.dart';
import 'package:ons/screens/reader.dart';
import 'package:ons/screens/times.dart';
import 'package:ons/services/compass.dart';
import 'package:ons/services/location.dart';
import 'package:ons/services/notifications.dart';
import 'package:ons/state/app_state.dart';

// متغيرات البيئة لا تصل إلى Dart في iOS، فالمسار يُثبَّت عند البناء ونوع الجهاز من شاشته.
final dir = '${const String.fromEnvironment('OUT')}/${_isPad ? 'ipad' : 'iphone'}';
bool get _isPad {
  final v = WidgetsBinding.instance.platformDispatcher.views.first;
  return v.physicalSize.shortestSide / v.devicePixelRatio >= 600;
}

final _log = StringBuffer();

void say(String s) {
  print('CHECK $s');
  _log.writeln(s);
  File('$dir/report.txt').writeAsStringSync('$_log');
}

Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

/// يطلب من السكربت صورة للشاشة وينتظرها.
Future<void> shot(String name) async {
  await wait(1500);
  final f = File('$dir/$name.request')..writeAsStringSync('');
  for (var i = 0; i < 100 && f.existsSync(); i++) {
    await wait(200);
  }
}

Future<void> check(String name, Future<Object?> Function() f) async {
  try {
    say('$name: ${await f().timeout(const Duration(seconds: 25))}');
  } catch (e) {
    say('$name: FAILED $e');
  }
}

Future<void> main() async {
  ons.main();
  final old = FlutterError.onError;
  FlutterError.onError = (d) {
    say('FLUTTER ERROR: ${d.exceptionAsString().split('\n').first}');
    old?.call(d);
  };
  while (ons.navKey.currentContext == null ||
      !AppScope.read(ons.navKey.currentContext!).ready) {
    await wait(200);
  }
  say('started');
  final app = AppScope.read(ons.navKey.currentContext!);
  final nav = ons.navKey.currentState!;
  for (var i = 0; i < 60 && !app.prefs.locationSet; i++) {
    await wait(500);
  }
  say('location: ${app.prefs.cityId} ${app.prefs.placeName} ${app.prefs.country}');
  await wait(5000);
  await shot('1-home');

  void tab(int i) {
    void visit(Element e) {
      if (e is StatefulElement && e.widget is ons.Shell) {
        (e.state as dynamic).setTab(i);
      } else {
        e.visitChildren(visit);
      }
    }

    WidgetsBinding.instance.rootElement!.visitChildren(visit);
  }

  for (final (i, n) in [
    (1, '2-awrad'),
    (2, '3-subha'),
    (3, '4-quran'),
    (4, '5-settings'),
  ]) {
    tab(i);
    await shot(n);
  }
  tab(0);

  Future<void> page(String n, Widget w) async {
    unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => w)));
    await shot(n);
    nav.pop();
    await wait(600);
  }

  final g = groupOfSlot('subh')!;
  await page('6-reader', ReaderScreen(section: g.sections(app.book).first, group: g));
  final closing = groupOfSlot('ghurub')!;
  for (final e in closing.entries.where((e) => e.label.contains('محاسبة'))) {
    await page('12-muhasaba', ClosingEntryScreen(group: closing, entry: e));
  }
  await page('7-times', const BarePage('مواقيت الصلاة', PrayerTimesScreen()));
  await page('8-qibla', const BarePage('القبلة', QiblaScreen()));
  await page('9-calendar', const BarePage('التقويم', CalendarScreen()));
  await page('10-reminders', const RemindersScreen());

  await check('location service', () async {
    final t = Stopwatch()..start();
    final perm = await Geolocator.checkPermission();
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return '$perm, ${p.latitude} ${p.longitude}, ${t.elapsedMilliseconds} ms';
  });
  await check('place name', () async {
    final t = Stopwatch()..start();
    return '${await LocationService.placeOf(24.7136, 46.6753)}, ${t.elapsedMilliseconds} ms';
  });
  await check('notification permission', Notifications.instance.requestPermission);
  await check('pending notifications', () async {
    app.updatePrefs((p) {
      for (final k in p.reminders.keys.toList()) {
        p.reminders[k] = (on: true, before: p.reminders[k]!.before);
      }
    });
    await Notifications.instance.reschedule(app);
    return (await FlutterLocalNotificationsPlugin().pendingNotificationRequests()).length;
  });
  await check('test notification', () async {
    await Notifications.instance.test(app, 'subh');
    await shot('11-notification');
    return 'sent';
  });
  await check('arabic voices', () async {
    final v = await FlutterTts().getVoices as List;
    return [
      for (final x in v)
        if ('${(x as Map)['locale']}'.startsWith('ar'))
          '${x['name']}/${x['locale']}/${x['gender']}',
    ];
  });
  await check('screen channel', () async {
    await const MethodChannel('ons/screen').invokeMethod<void>('keepOn', true);
    return 'ok';
  });
  await check('compass (no sensor in a simulator)', () async {
    try {
      return (await compassStream(24.7, 46.7).first).heading;
    } on PlatformException catch (e) {
      return e.code;
    }
  });
  // لا يفشل الفحص إن عجز المحاكي نفسه عن الصوت (انظر ios_audio_probe.swift).
  await check('audio', () async {
    final p = AudioPlayer();
    final d = await p.setFilePath(
      '${File(Platform.resolvedExecutable).parent.path}/uns_bell.caf',
    );
    unawaited(p.play());
    await wait(1000);
    return 'duration $d, position ${p.position}';
  });
  say('DONE');
}
