import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_pray/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> withAccuracy(double accuracy) async {
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    state.hasHeading = true;
    state.headingAccuracy = accuracy;
    return state;
  }

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Android asks for calibration until the compass reports high accuracy', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect((await withAccuracy(15)).needsCalibration, isFalse); // high
    expect((await withAccuracy(30)).needsCalibration, isTrue); // medium
    expect((await withAccuracy(45)).needsCalibration, isTrue); // low
    expect((await withAccuracy(-1)).needsCalibration, isTrue); // unknown
  });

  test('iOS asks for calibration above 20 degrees of error', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect((await withAccuracy(12)).needsCalibration, isFalse);
    expect((await withAccuracy(20)).needsCalibration, isFalse);
    expect((await withAccuracy(25)).needsCalibration, isTrue);
  });

  test('no warning before the compass has given a heading', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final state = await withAccuracy(45);
    state.hasHeading = false;
    expect(state.needsCalibration, isFalse);
  });
}
