import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_pray/prayer_calc.dart';
import 'package:just_pray/widget_sync.dart';

void main() {
  const lat = 13.7563, lng = 100.5018;

  test('iOS gets the location and the Swift app\'s setting values, no times', () {
    final a = WidgetSync.arguments(
      lat: lat,
      lng: lng,
      method: CalcMethod.singapore,
      madhab: AsrMadhab.hanafi,
      platform: TargetPlatform.iOS,
    );
    expect(a['lat'], lat);
    expect(a['lng'], lng);
    expect(a['method'], CalcMethod.singapore.legacyRaw);
    expect(a['madhab'], AsrMadhab.hanafi.legacyRaw);
    expect(a.containsKey('days'), isFalse);
  });

  test('adjusted times reach both widgets', () {
    const adjust = [2, 0, 0, 0, -3, 0];
    Map<String, Object> args(TargetPlatform p, List<int> adjust) => WidgetSync.arguments(
      lat: lat,
      lng: lng,
      method: CalcMethod.mwl,
      madhab: AsrMadhab.shafii,
      platform: p,
      adjust: adjust,
      now: DateTime(2026, 12, 8),
    );
    expect(args(TargetPlatform.iOS, adjust)['adjust'], adjust);
    final plain = (args(TargetPlatform.android, const [0, 0, 0, 0, 0, 0])['days']! as List<List<int>>).first;
    final moved = (args(TargetPlatform.android, adjust)['days']! as List<List<int>>).first;
    expect([for (var i = 0; i < 6; i++) (moved[i] - plain[i]) ~/ 60000], adjust);
  });

  test('Android gets the days of times, matching the app\'s own calculation', () {
    final now = DateTime(2026, 12, 8, 15, 30);
    final a = WidgetSync.arguments(
      lat: lat,
      lng: lng,
      method: CalcMethod.mwl,
      madhab: AsrMadhab.shafii,
      platform: TargetPlatform.android,
      now: now,
    );
    final days = a['days']! as List<List<int>>;
    expect(days, hasLength(WidgetSync.androidDays));
    expect(days.every((d) => d.length == 6), isTrue);
    for (var i = 0; i < days.length; i++) {
      final expected = PrayerCalc.times(DateTime(2026, 12, 8 + i, 12), latitude: lat, longitude: lng).list;
      expect(days[i], [for (final t in expected) t.millisecondsSinceEpoch]);
      // each day's times are in order, and each day starts after the one before
      for (var p = 1; p < 6; p++) {
        expect(days[i][p], greaterThan(days[i][p - 1]));
      }
      if (i > 0) expect(days[i][0], greaterThan(days[i - 1][5]));
    }
    // the first day is today's, so today's later prayers are still there for the widget
    expect(DateTime.fromMillisecondsSinceEpoch(days[0][5]).day, 8);
  });
}
