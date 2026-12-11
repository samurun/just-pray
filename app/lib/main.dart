import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app_state.dart';
import 'home.dart';
import 'look.dart';
import 'quran.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['LINE Seed Sans TH'], await rootBundle.loadString('assets/fonts/OFL.txt'));
    yield LicenseEntryWithLineBreaks(['Amiri Quran'], await rootBundle.loadString('assets/fonts/AmiriQuran-OFL.txt'));
    final quran = await rootBundle.loadString(Quran.asset);
    yield LicenseEntryWithLineBreaks(['Tanzil Quran Text'], quran.substring(quran.indexOf('#')));
  });
  final state = await AppState.load();
  runApp(JustPrayApp(state: state));
}

class JustPrayApp extends StatelessWidget {
  const JustPrayApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      title: 'Time to Pray',
      debugShowCheckedModeBanner: false,
      // iOS look and behaviour on Android too, so both platforms match
      theme: const CupertinoThemeData(
        primaryColor: CupertinoDynamicColor.withBrightness(color: Color(0xFF007A50), darkColor: Color(0xFF34D293)),
        textTheme: CupertinoTextThemeData(
          textStyle: TextStyle(fontFamily: kFont, fontSize: 17),
          // buttons take these instead, which are the system font unless set
          actionTextStyle: TextStyle(fontFamily: kFont, fontSize: 17),
          actionSmallTextStyle: TextStyle(fontFamily: kFont, fontSize: 15),
        ),
      ),
      // English first: devices in any other language fall back to it, not to Thai
      supportedLocales: const [Locale('en'), Locale('th')],
      localizationsDelegates: GlobalCupertinoLocalizations.delegates,
      home: HomeScreen(state: state),
    );
  }
}
