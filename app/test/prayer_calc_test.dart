import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_pray/prayer_calc.dart';

// golden.json comes from the Swift app (tools/golden.swift), so these tests prove the
// Dart port gives the same answers to the second.
void main() {
  final golden = jsonDecode(File('test/golden.json').readAsStringSync()) as Map<String, dynamic>;

  group('prayer times match Swift', () {
    for (final c in (golden['times'] as List).cast<Map<String, dynamic>>()) {
      final name = '${c['city']} ${c['date']} ${c['method']}/${c['madhab']}';
      test(name, () {
        final offset = Duration(minutes: ((c['offsetHours'] as num) * 60).round());
        final day = DateTime.parse(c['date'] as String);
        // noon local on that day, as the Swift generator used
        final noon = DateTime.utc(day.year, day.month, day.day, 12).subtract(offset);
        final t = PrayerCalc.times(
          noon,
          latitude: (c['lat'] as num).toDouble(),
          longitude: (c['lng'] as num).toDouble(),
          utcOffset: offset,
          method: CalcMethod.values.byName(c['method'] as String),
          madhab: AsrMadhab.values.byName(c['madhab'] as String),
        );
        final got = t.list.map((d) => d.millisecondsSinceEpoch ~/ 1000).toList();
        expect(got, c['times']);
      });
    }
  });

  group('qibla matches Swift', () {
    for (final q in (golden['qibla'] as List).cast<Map<String, dynamic>>()) {
      test(q['city'], () {
        final lat = (q['lat'] as num).toDouble(), lng = (q['lng'] as num).toDouble();
        if (q['city'] != 'Makkah') {
          expect(PrayerCalc.qiblaBearing(lat, lng), closeTo((q['bearing'] as num).toDouble(), 1e-9));
        }
        expect(PrayerCalc.distanceToKaaba(lat, lng), closeTo((q['distanceKm'] as num).toDouble(), 1e-6));
      });
    }
  });

  test('Bangkok 4 Dec 2026 reads as expected', () {
    final t = PrayerCalc.times(
      DateTime.utc(2026, 12, 4, 5),
      latitude: 13.7563,
      longitude: 100.5018,
      utcOffset: const Duration(hours: 7),
    );
    String hm(DateTime d) {
      final l = d.add(const Duration(hours: 7));
      return '${l.hour}:${l.minute.toString().padLeft(2, '0')}';
    }

    expect(t.list.map(hm).toList(), ['5:11', '6:27', '12:09', '15:23', '17:48', '19:00']);
    expect(PrayerCalc.qiblaBearing(13.7563, 100.5018).round(), 287);
    expect(PrayerCalc.distanceToKaaba(13.7563, 100.5018).round(), 6451);
  });

  test('settings stored by the Swift app still load', () {
    expect(CalcMethod.fromName('Umm al-Qura (มักกะฮ์)'), CalcMethod.ummAlQura);
    expect(CalcMethod.fromName('isna'), CalcMethod.isna);
    expect(CalcMethod.fromName(null), CalcMethod.mwl);
    expect(AsrMadhab.fromName('ฮะนะฟี'), AsrMadhab.hanafi);
  });
}
