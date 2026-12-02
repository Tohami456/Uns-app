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
      await _tts.setSpeechRate(kIsWeb ? 0.8 : 0.42);
      _tts.setCompletionHandler(_clear);
      _tts.setCancelHandler(_clear);
      _tts.setErrorHandler((_) => _clear());
    } catch (_) {}
  }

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
