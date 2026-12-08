import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/screen_on.dart';
import '../state/app_state.dart';
import '../state/subha.dart';
import '../ui/theme.dart';

/// يحوّل ما يُكتب (عربيًّا أو لاتينيًّا) إلى أرقام لاتينية.
String asciiDigits(String s) {
  final out = StringBuffer();
  for (final u in s.runes) {
    if (u >= 0x30 && u <= 0x39) {
      out.writeCharCode(u);
    } else if (u >= 0x660 && u <= 0x669) {
      out.writeCharCode(u - 0x660 + 0x30);
    } else if (u >= 0x6F0 && u <= 0x6F9) {
      out.writeCharCode(u - 0x6F0 + 0x30);
    }
  }
  return out.toString();
}

class _Digits extends TextInputFormatter {
  final String Function(Object) show;
  _Digits(this.show);
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var d = asciiDigits(newValue.text);
    if (d.length > 6) d = d.substring(0, 6);
    final t = d.isEmpty ? '' : show(d);
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}

class SubhaScreen extends StatefulWidget {
  /// هل تبويب السبحة ظاهر؟ يتوقف الجرد عند مغادرته.
  final bool active;
  const SubhaScreen({super.key, this.active = true});
  @override
  State<SubhaScreen> createState() => _SubhaScreenState();
}

class _SubhaScreenState extends State<SubhaScreen> with WidgetsBindingObserver {
  Timer? _jard;
  late final Timer _clock;
  String _runDay = '';
  final _wird = TextEditingController();
  final _wirdFocus = FocusNode();

  bool get running => _jard != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // يعيد الرسم ليتصفر العدّ بعد منتصف الليل.
    _clock = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(SubhaScreen old) {
    super.didUpdateWidget(old);
    if (!widget.active) {
      _cancel();
      _wirdFocus.unfocus();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _stop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancel();
    _clock.cancel();
    _wird.dispose();
    _wirdFocus.dispose();
    super.dispose();
  }

  void _cancel() {
    if (_jard == null) return;
    _jard!.cancel();
    _jard = null;
    keepScreenOn(false);
  }

  void _stop() {
    if (_jard == null) return;
    _cancel();
    if (mounted) setState(() {});
  }

  void _start() {
    final app = AppScope.read(context);
    _runDay = app.dayKey();
    keepScreenOn(true);
    _jard = Timer.periodic(jardInterval, (_) {
      if (app.dayKey() != _runDay) {
        _stop();
        return;
      }
      _count(app);
    });
    setState(() {});
  }

  void _count(AppState app) {
    final k = app.subha.phrase;
    app.addSubha(k);
    final v = app.subhaCount(k);
    final reached = v == app.subha.target(k);
    if (app.prefs.vibrate) {
      if (reached || v % 33 == 0) {
        HapticFeedback.heavyImpact();
      } else if (!running) {
        HapticFeedback.selectionClick();
      }
    }
    if (reached) _stop();
  }

  void _tapBead() {
    final app = AppScope.read(context);
    if (!app.subha.jard[app.subha.phrase]) {
      _count(app);
    } else if (running) {
      _stop();
    } else {
      _start();
    }
  }

  void _pick(int k) {
    if (k == customSubha && AppScope.read(context).subha.custom.isEmpty) {
      _editCustom();
      return;
    }
    _cancel();
    _wirdFocus.unfocus();
    AppScope.read(context).updateSubha((s) => s.phrase = k);
    setState(() {});
  }

  /// يكتب المستخدم صيغته أو يعدّلها؛ وحفظها فارغةً يحذفها.
  Future<void> _editCustom() async {
    final app = AppScope.read(context);
    final field = TextEditingController(text: app.subha.custom);
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('أضف صيغة'),
        content: TextField(
          controller: field,
          autofocus: true,
          minLines: 2,
          maxLines: 6,
          maxLength: 400,
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontFamily: fText, fontSize: 20),
          decoration: const InputDecoration(
            hintText: 'اكتب الصيغة التي تريد التسبيح بها',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, field.text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    field.dispose();
    if (text == null || !mounted) return;
    _cancel();
    _wirdFocus.unfocus();
    app.updateSubha((s) {
      s.custom = text;
      if (text.isNotEmpty) {
        s.phrase = customSubha;
      } else if (s.phrase == customSubha) {
        s.phrase = 0;
      }
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final s = app.subha;
    final k = s.phrase;
    final today = app.dayKey();
    final n = s.countsOn(today)[k];
    final jard = s.jard[k];
    final target = s.target(k);
    final formula = s.text(k);

    final wanted = s.wird[k] == 0 ? '' : app.num(s.wird[k]);
    if (asciiDigits(_wird.text) != asciiDigits(wanted) &&
        !_wirdFocus.hasFocus) {
      _wird.text = wanted;
    }

    Widget chip(int i) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: OutlinedButton(
          onPressed: () => _pick(i),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(0, 42),
            backgroundColor: i == k ? c.green : c.surface,
            foregroundColor: i == k ? Colors.white : c.ink,
            side: BorderSide(color: i == k ? c.green : c.line),
          ),
          child: i == customSubha
              ? Text(
                  s.custom.isEmpty ? '+ أضف صيغة' : s.custom,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: fText, fontSize: 15),
                )
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    subhaShort[i],
                    style: const TextStyle(fontFamily: fText, fontSize: 15),
                  ),
                ),
        ),
      ),
    );

    Widget mode(String label, bool j) => Expanded(
      child: OutlinedButton(
        onPressed: () {
          _cancel();
          app.updateSubha((s) => s.jard[k] = j);
          setState(() {});
        },
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          backgroundColor: jard == j ? c.green : c.surface,
          foregroundColor: jard == j ? Colors.white : c.greenText,
          side: BorderSide(color: c.green),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: fUi,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );

    return Column(
      children: [
        const GreenHeader(title: 'السبحة', subtitle: 'اختر الصيغة ثم ابدأ التسبيح'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
            children: [
              for (var r = 0; r < subhaList.length; r += 3)
                Row(
                  children: [
                    for (var i = r; i < r + 3; i++)
                      i < subhaList.length ? chip(i) : const Spacer(),
                  ],
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 84),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      formula,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: fText,
                        fontWeight: FontWeight.w700,
                        height: 1.7,
                        color: c.reading,
                        fontSize: formula.length > 70
                            ? 19
                            : (formula.length > 45
                                  ? 22
                                  : (formula.length > 12 ? 27 : 34)),
                      ),
                    ),
                  ),
                ),
              ),
              if (k == customSubha)
                Center(
                  child: TextButton(
                    onPressed: _editCustom,
                    child: const Text('تعديل الصيغة'),
                  ),
                ),
              Center(
                child: _BeadRing(
                  filled: n % 33,
                  child: Semantics(
                    button: true,
                    label: 'تسبيحة',
                    child: Material(
                      key: const Key('subha-bead'),
                      shape: CircleBorder(
                        side: BorderSide(color: c.accent, width: 5),
                      ),
                      clipBehavior: Clip.antiAlias,
                      color: c.green,
                      child: InkWell(
                        onTap: _tapBead,
                        child: SizedBox(
                          width: 184,
                          height: 184,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                app.num(n),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 44,
                                  fontWeight: FontWeight.w700,
                                  height: 1.35,
                                ),
                              ),
                              Text(
                                target > 0
                                    ? (n >= target
                                          ? 'اكتمل وردك'
                                          : 'وِرْدِي: ${app.num(target)}')
                                    : 'الدورة ${app.num(n ~/ 33 + 1)}',
                                style: TextStyle(color: c.lite, fontSize: 13),
                              ),
                              Text(
                                jard
                                    ? (running
                                          ? 'اضغط للإيقاف'
                                          : 'اضغط لبدء الجرد')
                                    : 'اضغط للتسبيح',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: OutlinedButton(
                  onPressed: () {
                    _cancel();
                    app.resetSubha(k);
                    setState(() {});
                  },
                  child: const Text('تصفير العداد'),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  mode('سَقْطْ', false),
                  const SizedBox(width: 8),
                  mode('جَرْدْ', true),
                ],
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    children: [
                      FilledButton(
                        onPressed: () {
                          _wirdFocus.unfocus();
                          app.updateSubha((s) => s.wirdOn[k] = !s.wirdOn[k]);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: s.wirdOn[k] ? c.accent : c.surface,
                          foregroundColor: s.wirdOn[k]
                              ? const Color(0xFF3A2200)
                              : c.ink,
                          side: BorderSide(color: c.accent),
                          minimumSize: const Size(0, 46),
                        ),
                        child: const Text(
                          'وِرْدِي',
                          style: TextStyle(
                            fontFamily: fUi,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: s.wirdOn[k]
                            ? TextField(
                                key: ValueKey('wird-$k'),
                                controller: _wird,
                                focusNode: _wirdFocus,
                                keyboardType: TextInputType.number,
                                inputFormatters: [_Digits(app.num)],
                                onChanged: (v) {
                                  final x = int.tryParse(asciiDigits(v)) ?? 0;
                                  app.updateSubha((s) => s.wird[k] = x);
                                },
                                onTapOutside: (_) => _wirdFocus.unfocus(),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: 'اكتب العدد، مثل ${app.num(1000)}',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              )
                            : Text(
                                'هدف يومي اختياري لهذه الصيغة',
                                style: TextStyle(color: c.muted, fontSize: 13),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'الورد اليومي يبدأ وينتهي عند ${app.num('12:00')}، بحيث بعدها تتصفر كل العدادات وتحسب كإنجاز في وفائي.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// حلقة من ٣٣ حبة تمتلئ مع العدّ.
class _BeadRing extends StatelessWidget {
  final int filled;
  final Widget child;
  const _BeadRing({required this.filled, required this.child});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 236,
    height: 236,
    child: Stack(
      alignment: Alignment.center,
      children: [
        for (var i = 0; i < 33; i++)
          Positioned(
            left: 110 + 108 * math.cos(-math.pi / 2 - i * 2 * math.pi / 33),
            top: 110 + 108 * math.sin(-math.pi / 2 - i * 2 * math.pi / 33),
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? null : context.c.surface2,
                gradient: i < filled ? beadGradient : null,
              ),
            ),
          ),
        child,
      ],
    ),
  );
}
