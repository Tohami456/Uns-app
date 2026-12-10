import 'package:material_ui/material_ui.dart';

import '../services/location.dart';
import '../services/times.dart';
import '../state/app_state.dart';
import '../ui/theme.dart';

String locateMessage(Located r) => switch (r.status) {
  LocateStatus.ok => 'حُدّد موقعك: ${r.name}',
  LocateStatus.off => 'خدمة الموقع مغلقة في الجهاز، فعّلها ثم أعد المحاولة',
  LocateStatus.denied => 'لم يُسمح بالوصول إلى الموقع',
  LocateStatus.failed => 'تعذّر تحديد الموقع',
};

/// عند أول تشغيل: يطلب إذن الموقع مباشرة، فإن لم يتيسّر عرض اختيار المدينة يدويًا.
Future<void> firstRunLocation(BuildContext context, AppState app) async {
  if (app.prefs.locationSet) return;
  final r = await app.locate();
  if (r.status == LocateStatus.ok) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(locateMessage(r))),
      );
    }
    return;
  }
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ManualCitySheet(app: app, reason: locateMessage(r)),
  );
  // لا نسأل مرة أخرى عند كل تشغيل؛ يمكن التغيير من الإعدادات.
  if (!app.prefs.locationSet) app.updatePrefs((p) => p.locationSet = true);
}

class _ManualCitySheet extends StatelessWidget {
  final AppState app;
  final String reason;
  const _ManualCitySheet({required this.app, required this.reason});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                'اختر مدينتك لحساب مواقيت الصلاة',
                style: const TextStyle(
                  fontFamily: fDisplay,
                  fontSize: 18,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(reason, style: TextStyle(color: c.muted)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: FilledButton.icon(
                onPressed: () async {
                  final m = ScaffoldMessenger.of(context);
                  final nav = Navigator.of(context);
                  final r = await app.locate();
                  m.showSnackBar(SnackBar(content: Text(locateMessage(r))));
                  if (r.status == LocateStatus.ok) nav.pop();
                },
                icon: const Icon(Icons.my_location),
                label: const Text('حاول تحديد موقعي مرة أخرى'),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final x in cities)
                    ListTile(
                      title: Text(x.name),
                      onTap: () {
                        app.updatePrefs((p) {
                          p.cityId = x.id;
                          p.lat = x.lat;
                          p.lng = x.lng;
                          p.placeName = x.name;
                          p.locationSet = true;
                        }, reschedule: true);
                        Navigator.pop(context);
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
