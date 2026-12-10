import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_pray/app_state.dart';
import 'package:just_pray/l10n.dart';
import 'package:just_pray/look.dart';
import 'package:just_pray/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lets a sheet or page transition finish (the clock on screen never settles on its own).
Future<void> _run(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUpAll(() => initializeDateFormatting());

  testWidgets('home shows times and Qibla; settings sheet changes the method', (tester) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setPrefix(''); // the app reads the Swift app's keys without a prefix
    // values as the Swift app left them in UserDefaults
    SharedPreferences.setMockInitialValues({'lat': 13.7563, 'lng': 100.5018, 'method': 'Umm al-Qura (มักกะฮ์)'});
    final state = await AppState.load();
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    await tester.pumpWidget(JustPrayApp(state: state));
    await tester.pump();

    expect(find.text('Dhuhr'), findsWidgets); // twice while it is next
    expect(find.text('Isha'), findsWidgets);

    await tester.tap(find.text('Qibla'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('287°'), findsOneWidget);
    expect(find.text('6,451 km'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1)); // sheet slides up
    for (final label in ['Done', 'Times']) {
      final text = tester.renderObject<RenderParagraph>(find.text(label));
      expect(text.text.style?.fontFamily, 'LINESeedSansTH', reason: label);
    }
    expect(state.method.name, 'ummAlQura');
    await tester.tap(find.text('Calculation Method'));
    await _run(tester);
    await tester.tap(find.text('Karachi'));
    await tester.pump();
    expect(state.method.name, 'karachi');

    // Android's back goes back to the first page, then closes the sheet
    await tester.binding.handlePopRoute();
    await _run(tester);
    expect(find.text('Asr Time'), findsOneWidget);
    expect(find.text('Egyptian'), findsNothing);
    await tester.binding.handlePopRoute();
    await _run(tester);
    expect(find.text('Asr Time'), findsNothing);
  });

  for (final lang in ['en', 'th']) {
    testWidgets('every settings page fits a narrow phone with large text ($lang)', (tester) async {
      tester.view.physicalSize = const Size(640, 1280);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      SharedPreferences.setMockInitialValues({'lat': 13.7563, 'lng': 100.5018, 'notify': true, 'adjust_0': -30});
      final state = await AppState.load();
      tester.platformDispatcher.localesTestValue = [Locale(lang)];
      await tester.pumpWidget(JustPrayApp(state: state));
      await tester.pump();
      tester.takeException(); // only the sheet is checked here: the test font is wider than the app's
      final s = S.forLanguage(lang);
      await tester.tap(find.bySemanticsLabel(s.settings));
      await _run(tester);
      for (final page in [s.notifications, s.location, s.adjustTimes, s.method, s.asrTime]) {
        await tester.tap(find.text(page));
        await _run(tester);
        expect(tester.takeException(), isNull, reason: page);
        await tester.tap(find.bySemanticsLabel(s.back));
        await _run(tester);
      }
    });
  }

  testWidgets('with no location, a province picked by hand gives the times', (tester) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load();
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    await tester.pumpWidget(JustPrayApp(state: state));
    await tester.pump();
    expect(state.timesOn(DateTime(2026, 12, 10)), isNull);

    await tester.tap(find.text('Choose a Province'));
    await _run(tester);
    expect(find.text('Automatic'), findsNothing);
    await tester.enterText(find.byType(CupertinoSearchTextField), 'ยะลา');
    await tester.pump();
    expect(find.text('Bangkok'), findsNothing);
    await tester.tap(find.text('Yala'));
    await _run(tester);
    expect(find.byType(CupertinoSearchTextField), findsNothing); // the sheet closed
    expect(find.text('Yala'), findsOneWidget);
    expect(find.text('Dhuhr'), findsWidgets); // twice while it is next
    expect(state.qiblaCoordinate, state.coordinate);
  });

  test('a picked province wins over GPS, is remembered, and can be undone', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const gps = MethodChannel('flutter.baseflow.com/geolocator');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(gps, (_) async => false); // location services off
    addTearDown(() => messenger.setMockMethodCallHandler(gps, null));
    SharedPreferences.setMockInitialValues({'lat': 13.7, 'lng': 100.5, 'province': 'Yala'});
    final state = await AppState.load();
    expect(state.province!.en, 'Yala');
    expect(state.coordinate!.lat, 6.5411);
    expect(state.qiblaCoordinate!.lat, 13.7); // where the phone is
    state.locationProblem = LocationProblem.denied; // that could be out of date
    expect(state.qiblaCoordinate!.lat, 6.5411);
    state.chosenProvince = null;
    expect(state.province!.en, 'Bangkok');
    SharedPreferences.setMockInitialValues({'province': 'Atlantis'});
    expect((await AppState.load()).province, isNull);
  });

  testWidgets('adjusting a time moves it, stops at the limit, and resets', (tester) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    SharedPreferences.setMockInitialValues({'lat': 13.7563, 'lng': 100.5018, 'adjust_4': 29});
    final state = await AppState.load();
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    await tester.pumpWidget(JustPrayApp(state: state));
    await tester.pump();
    final day = DateTime(2026, 12, 10, 12);
    final fajr = state.timesOn(day)!.fajr;

    await tester.tap(find.bySemanticsLabel('Settings'));
    await _run(tester);
    expect(find.text('1 adjusted'), findsOneWidget);
    await tester.tap(find.text('Adjust Times'));
    await _run(tester);
    await tester.tap(find.bySemanticsLabel('Fajr 1 minute later'));
    await tester.tap(find.bySemanticsLabel('Fajr 1 minute later'));
    await tester.pump();
    expect(find.text('+2 min'), findsOneWidget);
    expect(state.timesOn(day)!.fajr.difference(fajr), const Duration(minutes: 2));

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.bySemanticsLabel('Maghrib 1 minute later'));
      await tester.pump();
    }
    expect(state.adjustFor(4), AppState.maxAdjust);

    await tester.tap(find.text('Reset All'));
    await tester.pump();
    expect(state.adjustments, everyElement(0));
    expect(state.timesOn(day)!.fajr, fajr);
  });

  testWidgets('a device language other than Thai or English gets English, not Thai', (tester) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'lat': 13.7563, 'lng': 100.5018});
    final state = await AppState.load();
    tester.platformDispatcher.localesTestValue = const [Locale('ms')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(JustPrayApp(state: state));
    await tester.pump();
    expect(find.text('Qibla'), findsOneWidget);
    expect(find.text('กิบลัต'), findsNothing);
  });

  testWidgets('follows the phone between light and dark mode', (tester) async {
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    SharedPreferences.setMockInitialValues({'lat': 13.7563, 'lng': 100.5018});
    final state = await AppState.load();
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    await tester.pumpWidget(JustPrayApp(state: state));
    for (final (mode, look) in [(Brightness.light, Look.light), (Brightness.dark, Look.dark)]) {
      tester.platformDispatcher.platformBrightnessTestValue = mode;
      await tester.pump();
      expect(find.byWidgetPredicate((w) => w is ColoredBox && w.color == look.paper), findsWidgets, reason: '$mode');
    }
  });
}
