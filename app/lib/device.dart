// Two small things asked of the phone itself.
import 'package:flutter/services.dart';

class Device {
  static const _channel = MethodChannel('justpray/device');

  static Future<void> _call(String method, Object argument) async {
    try {
      await _channel.invokeMethod<void>(method, argument);
    } on PlatformException catch (_) {
    } on MissingPluginException catch (_) {} // in tests
  }

  static Future<void> keepAwake(bool on) => _call('keepAwake', on);

  /// Opens [url] in the browser.
  static Future<void> open(String url) => _call('open', url);
}
