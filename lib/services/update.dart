import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/content.dart';
import '../ui/theme.dart';

/// نسخة التطبيق المثبّتة: الاسم (مثل 1.4.0) ورقم البناء الذي يزيد مع كل APK.
class AppVersion {
  final String name;
  final int build;
  const AppVersion(this.name, this.build);

  static AppVersion? _cached;
  static Future<AppVersion> current() async {
    if (_cached != null) return _cached!;
    try {
      final i = await PackageInfo.fromPlatform();
      return _cached = AppVersion(i.version, int.tryParse(i.buildNumber) ?? 0);
    } catch (_) {
      return const AppVersion('', 0);
    }
  }
}

/// ما في ملف content/version.json: آخر نسخة منشورة ورابط تحميلها.
class UpdateInfo {
  final String version;
  final int build;
  final String url;
  final List<String> notes;
  const UpdateInfo({
    required this.version,
    required this.build,
    required this.url,
    required this.notes,
  });

  factory UpdateInfo.fromJson(Map<String, dynamic> j) {
    final n = j['notes'];
    return UpdateInfo(
      version: '${j['version'] ?? ''}'.trim(),
      build: int.tryParse('${j['build'] ?? ''}') ?? 0,
      url: '${j['url'] ?? ''}'.trim(),
      notes: n is List
          ? [for (final x in n) '$x'.trim()].where((x) => x.isNotEmpty).toList()
          : n is String && n.trim().isNotEmpty
          ? [n.trim()]
          : const [],
    );
  }

  /// أحدث من المثبّتة؟ يُقارَن رقم البناء إن وُجد في الطرفين، وإلا اسم النسخة.
  bool isNewerThan(AppVersion v) {
    if (build > 0 && v.build > 0) return build > v.build;
    return compareVersions(version, v.name) > 0;
  }

  /// مفتاح يميّز هذه النسخة عند تأجيلها.
  String get key => '$version+$build';
}

/// يقارن «1.10.0» بـ«1.9.2» رقمًا رقمًا.
int compareVersions(String a, String b) {
  List<int> parts(String s) => [
    for (final p in s.split('+').first.split('.')) int.tryParse(p.trim()) ?? 0,
  ];
  final x = parts(a), y = parts(b);
  for (var i = 0; i < x.length || i < y.length; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d.sign;
  }
  return 0;
}

abstract final class UpdateService {
  /// «لاحقًا» يؤجّل التنبيه بالنسخة نفسها هذه المدة.
  static const snooze = Duration(days: 3);
  static const _kLater = 'updateLater';

  /// يقرأ آخر نسخة منشورة؛ null إن لم يتيسّر (بلا إنترنت مثلًا).
  static Future<UpdateInfo?> fetch() async {
    for (final root in contentRoots) {
      try {
        final r = await http
            .get(
              Uri.parse(
                '${root}version.json?t=${DateTime.now().millisecondsSinceEpoch ~/ 60000}',
              ),
            )
            .timeout(const Duration(seconds: 10));
        if (r.statusCode != 200) continue;
        final j = jsonDecode(utf8.decode(r.bodyBytes));
        if (j is! Map<String, dynamic>) continue;
        final u = UpdateInfo.fromJson(j);
        if (u.url.isEmpty || (u.version.isEmpty && u.build == 0)) continue;
        return u;
      } catch (_) {}
    }
    return null;
  }

  /// عند فتح التطبيق: يُظهر التنبيه بصمت إن وُجدت نسخة أحدث ولم تؤجَّل.
  static Future<void> checkOnLaunch(BuildContext context) async {
    final u = await fetch();
    if (u == null || !context.mounted) return;
    final v = await AppVersion.current();
    if (!u.isNewerThan(v) || !context.mounted) return;
    final sp = await SharedPreferences.getInstance();
    final later = sp.getString(_kLater)?.split('|');
    if (later != null && later.length == 2 && later[0] == u.key) {
      final at = DateTime.tryParse(later[1]);
      if (at != null && DateTime.now().difference(at) < snooze) return;
    }
    if (!context.mounted) return;
    final postponed = await showUpdateDialog(context, u);
    if (postponed) {
      await sp.setString(_kLater, '${u.key}|${DateTime.now().toIso8601String()}');
    }
  }

  /// من الإعدادات: يتحقق الآن ويُخبر بالنتيجة.
  static Future<void> checkManually(BuildContext context) async {
    final m = ScaffoldMessenger.of(context);
    m.showSnackBar(const SnackBar(content: Text('جارٍ التحقق من التحديثات…')));
    final u = await fetch();
    final v = await AppVersion.current();
    m.hideCurrentSnackBar();
    if (u == null) {
      m.showSnackBar(
        const SnackBar(content: Text('تعذّر التحقق، تأكد من الاتصال بالإنترنت')),
      );
    } else if (!u.isNewerThan(v)) {
      m.showSnackBar(
        const SnackBar(content: Text('لديك أحدث نسخة من أُنْس')),
      );
    } else if (context.mounted) {
      await showUpdateDialog(context, u);
    }
  }
}

/// نافذة «يوجد تحديث جديد». تعيد true إن اختار «لاحقًا».
Future<bool> showUpdateDialog(BuildContext context, UpdateInfo u) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => _UpdateDialog(u),
  );
  return r ?? true;
}

class _UpdateDialog extends StatelessWidget {
  final UpdateInfo u;
  const _UpdateDialog(this.u);

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Dialog(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      backgroundColor: c.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HeaderBackground(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              child: Column(
                children: [
                  Icon(Icons.system_update_rounded, color: c.lite, size: 40),
                  const SizedBox(height: 8),
                  Text(
                    'يوجد تحديث جديد',
                    style: TextStyle(
                      fontFamily: fText,
                      fontWeight: FontWeight.w700,
                      fontSize: 24,
                      color: c.lite,
                    ),
                  ),
                  if (u.version.isNotEmpty)
                    Text(
                      'النسخة ${u.version}',
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                ],
              ),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (u.notes.isEmpty)
                    const Text(
                      'نزّل النسخة الجديدة لتحصل على آخر التحسينات.',
                      style: TextStyle(fontSize: 15, height: 1.7),
                    ),
                  if (u.notes.isNotEmpty) ...[
                    Text(
                      'ما الجديد',
                      style: TextStyle(
                        color: c.greenText,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final n in u.notes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 9, left: 8),
                              child: Icon(Icons.circle, size: 6, color: c.gold),
                            ),
                            Expanded(
                              child: Text(
                                n,
                                style: const TextStyle(fontSize: 15, height: 1.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.green,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: () async {
                      Navigator.pop(context, false);
                      await launchUrl(
                        Uri.parse(u.url),
                        mode: LaunchMode.externalApplication,
                      );
                    },
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('تحميل التحديث'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.muted,
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('لاحقًا'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
