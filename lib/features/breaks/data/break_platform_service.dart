import 'package:flutter/services.dart';

class BreakPlatformService {
  static const MethodChannel _channel = MethodChannel('blink/foreground');

  Future<T?> invokeMethod<T>(String method, [dynamic arguments]) {
    return _channel.invokeMethod<T>(method, arguments);
  }

  void setMethodCallHandler(
    Future<dynamic> Function(MethodCall call)? handler,
  ) {
    _channel.setMethodCallHandler(handler);
  }
}
