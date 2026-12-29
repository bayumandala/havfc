import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

abstract final class RecapShare {
  static const _channel = MethodChannel('com.havlabs.havfc/share');
  static bool get supported =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
  static Future<void> send(Object content) =>
      _channel.invokeMethod<void>('share', content);
}
