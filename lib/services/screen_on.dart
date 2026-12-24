import 'package:flutter/services.dart';

const _channel = MethodChannel('ons/screen');

/// يبقي الشاشة مضاءة (أندرويد وiOS)؛ ويُتجاهل حيث لا يتوفر.
Future<void> keepScreenOn(bool on) async {
  try {
    await _channel.invokeMethod<void>('keepOn', on);
  } catch (_) {}
}
