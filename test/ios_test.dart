import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ons/services/notifications.dart';
import 'package:ons/services/update.dart';

void main() {
  test('iOS keeps every task and the nearest wird reminders within 64', () {
    final now = DateTime(2026, 12, 24);
    DateTime h(int n) => now.add(Duration(hours: n));
    final tasks = [h(900), h(3)];
    final awrad = [for (var i = 80; i > 0; i--) h(i)];
    final l = Notifications.fitIos(tasks, awrad, (t) => t);
    expect(l, hasLength(Notifications.iosLimit));
    expect(l.take(2), tasks);
    expect(l[2], h(1));
    expect(l.last, h(62));
  });

  test('fewer reminders than the limit are all kept', () {
    final a = [DateTime(2026, 2), DateTime(2026)];
    expect(Notifications.fitIos(<DateTime>[], a, (t) => t), [a[1], a[0]]);
  });

  test('the APK update is never offered on iOS', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(UpdateService.hasDownload, isFalse);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(UpdateService.hasDownload, isTrue);
    debugDefaultTargetPlatformOverride = null;
  });

  test('the sounds named in the code are in the Xcode project', () {
    final code = File('lib/services/notifications.dart').readAsStringSync();
    final project = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();
    final names = RegExp(r"'(\w+\.caf)'").allMatches(code).map((m) => m[1]!);
    expect(names, isNotEmpty);
    for (final n in names) {
      expect(File('ios/Runner/$n').existsSync(), isTrue, reason: n);
      expect(project, contains('$n in Resources'), reason: n);
    }
  });
}
