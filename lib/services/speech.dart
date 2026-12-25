import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// قراءة النصوص بصوت الجهاز (العربية). سيُستبدل لاحقًا بتلاوات مسجّلة.
class Speech extends ChangeNotifier {
  Speech._();
  static final instance = Speech._();

  final _tts = FlutterTts();
  bool _init = false;

  /// معرّف البند الذي يُقرأ الآن.
  Object? speaking;

  Future<void> _setup() async {
    if (_init) return;
    _init = true;
    try {
      await _tts.setLanguage('ar');
      await _pickMaleVoice();
      await _tts.setSpeechRate(kIsWeb ? 0.8 : 0.42);
      _tts.setCompletionHandler(_clear);
      _tts.setCancelHandler(_clear);
      _tts.setErrorHandler((_) => _clear());
    } catch (_) {}
  }

  /// أصوات رجالية معروفة في محرّك Google للعربية (ar-xa-x-arc و ar-xa-x-ard).
  static const _knownMale = [
    '-arc-',
    '-ard-',
    'maged',
    'majed',
    'tarik',
    'naayf',
    'hamed',
    'shakir',
  ];

  /// يختار صوتًا عربيًا رجاليًا إن وُجد على الجهاز، وإلا يخفّض طبقة الصوت.
  Future<void> _pickMaleVoice() async {
    Map<String, String>? chosen;
    try {
      final voices = await _tts.getVoices;
      if (voices is List) {
        final ar = [
          for (final v in voices)
            if (v is Map &&
                '${v['locale'] ?? ''}'.toLowerCase().startsWith('ar'))
              {for (final e in v.entries) '${e.key}': '${e.value}'},
        ];
        bool male(Map<String, String> v) {
          final g = (v['gender'] ?? '').toLowerCase();
          if (g == 'male') return true;
          if (g == 'female') return false;
          final n = (v['name'] ?? '').toLowerCase();
          if (n.contains('female')) return false;
          return n.contains('male') || _knownMale.any(n.contains);
        }

        final m = ar.where(male).toList()
          ..sort((a, b) => _net(a).compareTo(_net(b)));
        if (m.isNotEmpty) chosen = m.first;
      }
      if (chosen != null) {
        await _tts.setVoice({
          'name': chosen['name']!,
          'locale': chosen['locale']!,
        });
        await _tts.setPitch(0.95);
      } else {
        // لا صوت رجالي مثبّت: نخفض الطبقة ليقترب من صوت الرجل.
        await _tts.setPitch(0.7);
      }
    } catch (_) {
      try {
        await _tts.setPitch(0.7);
      } catch (_) {}
    }
    maleVoice = chosen != null;
  }

  /// الأصوات المحلية أولًا (لا تحتاج إنترنت).
  static int _net(Map<String, String> v) =>
      (v['name'] ?? '').contains('network') ? 1 : 0;

  /// هل وُجد صوت رجالي حقيقي على الجهاز؟
  bool maleVoice = false;

  void _clear() {
    speaking = null;
    notifyListeners();
  }

  Future<void> toggle(Object id, String text) async {
    await _setup();
    if (speaking == id) {
      await stop();
      return;
    }
    await _tts.stop();
    speaking = id;
    notifyListeners();
    try {
      await _tts.speak(text);
    } catch (_) {
      _clear();
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
    _clear();
  }
}
