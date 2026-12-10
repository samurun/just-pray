import 'package:flutter_test/flutter_test.dart';
import 'package:just_pray/provinces.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_pray/app_state.dart';

void main() {
  test('search matches Thai and English names, ignoring case and spaces', () {
    expect(Province.search('', thai: true).length, 77);
    expect(Province.search('CHONBURI', thai: false).single.en, 'Chon Buri');
    expect(Province.search('เชียง', thai: true).map((p) => p.en), ['Chiang Rai', 'Chiang Mai']);
    expect(Province.search('xyz', thai: true), isEmpty);
    expect(Province.all.map((p) => p.id).toSet().length, 77);
  });

  test('77 provinces, unique names, all inside Thailand', () {
    expect(Province.all, hasLength(77));
    expect(Province.all.map((p) => p.th).toSet(), hasLength(77));
    expect(Province.all.map((p) => p.en).toSet(), hasLength(77));
    for (final p in Province.all) {
      expect(p.lat, inInclusiveRange(5.6, 20.5), reason: p.en);
      expect(p.lng, inInclusiveRange(97.3, 105.7), reason: p.en);
    }
  });

  test('each provincial seat finds its own province, and no two seats sit on top of each other', () {
    for (final p in Province.all) {
      expect(Province.nearest(p.lat, p.lng), same(p));
    }
    for (final a in Province.all) {
      for (final b in Province.all) {
        if (identical(a, b)) continue;
        expect(Province.distanceKm(a.lat, a.lng, b.lat, b.lng), greaterThan(10), reason: '${a.en}/${b.en}');
      }
    }
  });

  test('places in Thailand get their province; places abroad get none', () {
    expect(Province.nearest(7.0086, 100.4747)?.en, 'Songkhla'); // Hat Yai
    expect(Province.nearest(18.7960, 98.9530)?.en, 'Chiang Mai'); // Nimman
    expect(Province.nearest(13.6900, 100.7501)?.en, 'Samut Prakan'); // Suvarnabhumi
    expect(Province.nearest(3.1390, 101.6869), isNull); // Kuala Lumpur
    expect(Province.nearest(21.4225, 39.8262), isNull); // Makkah
    expect(Province.nearest(35.6762, 139.6503), isNull); // Tokyo
  });

  test('distance is right for a known pair', () {
    // Bangkok to Chiang Mai is about 580 km in a straight line
    expect(Province.distanceKm(13.7563, 100.5018, 18.7883, 98.9853), closeTo(580, 15));
  });

  test('times follow the province in Thailand, the GPS position elsewhere', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setPrefix(''); // the app reads the Swift app's keys without a prefix
    SharedPreferences.setMockInitialValues({'lat': 7.0086, 'lng': 100.4747}); // Hat Yai
    var state = await AppState.load();
    expect(state.province?.en, 'Songkhla');
    expect(state.coordinate, (lat: 7.1898, lng: 100.5954));
    expect(state.gpsCoordinate, (lat: 7.0086, lng: 100.4747));

    SharedPreferences.setMockInitialValues({'lat': 3.139, 'lng': 101.6869}); // Kuala Lumpur
    state = await AppState.load();
    expect(state.province, isNull);
    expect(state.coordinate, (lat: 3.139, lng: 101.6869));
  });
}
