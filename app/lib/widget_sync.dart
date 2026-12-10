// Hands the location and settings to the home-screen widget on each platform.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'prayer_calc.dart';

class WidgetSync {
  static const _channel = MethodChannel('justpray/widget');

  /// Days of times handed to the Android widget; it asks to open the app once they run out.
  static const androidDays = 14;

  /// The iOS widget computes times itself from the location and settings (Swift values,
  /// as the Swift app stored them). The Android widget gets the times worked out here,
  /// [androidDays] days from the start of [now]'s day, as milliseconds since the epoch.
  static Map<String, Object> arguments({
    required double lat,
    required double lng,
    required CalcMethod method,
    required AsrMadhab madhab,
    required TargetPlatform platform,
    List<int> adjust = const [0, 0, 0, 0, 0, 0],
    DateTime? now,
  }) {
    final args = <String, Object>{
      'lat': lat,
      'lng': lng,
      'method': method.legacyRaw,
      'madhab': madhab.legacyRaw,
      'adjust': adjust,
    };
    if (platform == TargetPlatform.android) {
      final n = now ?? DateTime.now();
      args['days'] = [
        for (var i = 0; i < androidDays; i++)
          [
            for (final t in PrayerCalc.times(
              DateTime(n.year, n.month, n.day + i, 12),
              latitude: lat,
              longitude: lng,
              method: method,
              madhab: madhab,
            ).adjusted(adjust).list)
              t.millisecondsSinceEpoch,
          ],
      ];
    }
    return args;
  }

  static Future<void> push({
    required double lat,
    required double lng,
    required CalcMethod method,
    required AsrMadhab madhab,
    required List<int> adjust,
  }) async {
    final platform = defaultTargetPlatform;
    if (kIsWeb || (platform != TargetPlatform.iOS && platform != TargetPlatform.android)) return;
    try {
      await _channel.invokeMethod<void>(
        'save',
        arguments(lat: lat, lng: lng, method: method, madhab: madhab, adjust: adjust, platform: platform),
      );
    } on Exception catch (e) {
      // No widget side (tests, other platforms): the app works the same without it.
      debugPrint('widget sync skipped: $e');
    }
  }
}
