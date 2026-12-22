import 'package:material_ui/material_ui.dart';

import '../services/calc_method.dart';
import '../state/app_state.dart';
import '../state/prefs.dart';
import '../ui/theme.dart';

/// «الفجر ١٨٫٥° · العشاء بعد المغرب بـ٩٠ دقيقة».
String methodAngles(AppState app, CalcMethod m) {
  String deg(double d) {
    final s = app.num(d == d.roundToDouble() ? d.toInt() : d);
    return '${app.prefs.arabicDigits ? s.replaceAll('.', '٫') : s}°';
  }

  final isha = m.isha;
  if (isha != null) return 'الفجر ${deg(m.fajr)} · العشاء ${deg(isha)}';
  final ramadan = m.id == 'umm_al_qura' ? ' (${app.num(120)} في رمضان)' : '';
  return 'الفجر ${deg(m.fajr)} · العشاء بعد المغرب بـ${app.num(90)} دقيقة$ramadan';
}

/// لماذا هذه الطريقة؟
String methodReason(Prefs p) {
  if (p.method != autoMethod) return 'اخترتها يدويًا، ولا تتغيّر بتغيّر موقعك';
  final c = countryOf(p);
  if (c.code.isEmpty) return 'تلقائيًا، ولم يُعرف بلدك بعد';
  return c.name.isEmpty
      ? 'اختيرت تلقائيًا حسب بلدك'
      : 'اختيرت تلقائيًا لأن موقعك في ${c.name}';
}

/// الطريقة المعمول بها وسببها، وبالضغط تُغيَّر.
class CalcMethodTile extends StatelessWidget {
  const CalcMethodTile({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final m = activeMethod(app.prefs);
    final small = TextStyle(color: c.muted, fontSize: 13);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('طريقة الحساب', style: small),
          const SizedBox(height: 6),
          Material(
            color: c.goldSoft,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              key: const Key('calc-method'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => _choose(context, app),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(methodReason(app.prefs), style: small),
                          Text(methodAngles(app, m), style: small),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('تغيير'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _choose(BuildContext context, AppState app) async {
    final v = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MethodSheet(app: app),
    );
    if (v != null) app.updatePrefs((p) => p.method = v, reschedule: true);
  }
}

class _MethodSheet extends StatelessWidget {
  final AppState app;
  const _MethodSheet({required this.app});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final p = app.prefs;

    Widget option(String id, String title, String sub) {
      final on = p.method == id;
      return ListTile(
        key: Key('method-$id'),
        selected: on,
        selectedTileColor: c.goldSoft,
        selectedColor: Theme.of(context).colorScheme.onSurface,
        title: Text(
          title,
          style: TextStyle(fontWeight: on ? FontWeight.w700 : null),
        ),
        subtitle: Text(sub, style: TextStyle(color: c.muted, fontSize: 13)),
        trailing: on ? const Icon(Icons.check) : null,
        onTap: () => Navigator.pop(context, id),
      );
    }

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'طريقة حساب المواقيت',
                style: TextStyle(fontFamily: fDisplay, fontSize: 18),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  option(
                    autoMethod,
                    'تلقائي حسب بلدك',
                    'المناسبة لموقعك الآن: ${suggestedMethod(p).name}',
                  ),
                  const Divider(height: 1),
                  for (final m in calcMethods)
                    option(m.id, m.name, methodAngles(app, m)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
