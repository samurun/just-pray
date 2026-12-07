import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_pray/app_state.dart';
import 'package:just_pray/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => initializeDateFormatting());

  testWidgets('dial shows times and Qibla; settings sheet changes the method', (tester) async {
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

    expect(find.text('Dhuhr'), findsOneWidget);
    expect(find.text('Isha'), findsOneWidget);

    await tester.tap(find.text('Qibla'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('287°'), findsOneWidget);
    expect(find.text('6,451 km'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1)); // sheet slides up
    expect(state.method.name, 'ummAlQura');
    await tester.scrollUntilVisible(find.text('Karachi'), 200, scrollable: find.byType(Scrollable).last);
    await tester.pump();
    await tester.tap(find.text('Karachi'));
    await tester.pump();
    expect(state.method.name, 'karachi');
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
}
