import 'package:flutter/services.dart';

typedef NativeEventHandler = Future<dynamic> Function(MethodCall call);

class PlatformBridge {
  PlatformBridge._();

  static const MethodChannel _channel =
      MethodChannel('com.example.android_flutter_sample/native');

  static Future<String> getPlatformVersion() async {
    final version = await _channel.invokeMethod<String>('getPlatformVersion');
    return version ?? 'unknown';
  }

  static Future<int> addNumbers(int a, int b) async {
    final sum = await _channel.invokeMethod<int>(
      'addNumbers',
      <String, int>{'a': a, 'b': b},
    );
    return sum ?? 0;
  }

  static Future<void> startNativeTicker() async {
    await _channel.invokeMethod<void>('startNativeTicker');
  }

  static Future<void> stopNativeTicker() async {
    await _channel.invokeMethod<void>('stopNativeTicker');
  }

  static void setNativeEventHandler(NativeEventHandler? handler) {
    _channel.setMethodCallHandler(handler);
  }
}
