// The app's look: one green accent on white, or on near-black when the phone is in dark mode.
import 'package:cupertino_ui/cupertino_ui.dart';

class Look {
  const Look._({
    required this.paper,
    required this.box,
    required this.boxSoft,
    required this.accent,
    required this.accentDeep,
    required this.onAccent,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
  });

  /// The background.
  final Color paper;

  /// The next prayer's box, the toggle, and the part of the big time still to fill.
  final Color box;

  /// A quieter box, for rows on the settings sheet.
  final Color boxSoft;

  /// The big time, the chosen button and the Qibla arrow.
  final Color accent;

  /// The toggle's background when it sits on the accent.
  final Color accentDeep;

  /// Text on the accent.
  final Color onAccent;

  final Color ink, inkSoft, inkFaint;

  static const light = Look._(
    paper: Color(0xFFFFFFFF),
    box: Color(0xFFDDE5EE),
    boxSoft: Color(0xFFF1F4F8),
    accent: Color(0xFF007A50),
    accentDeep: Color(0xFF00613F),
    onAccent: Color(0xFFFFFFFF),
    ink: Color(0xFF17211D),
    inkSoft: Color(0xFF465A72),
    inkFaint: Color(0xFFA9B7C7),
  );

  static const dark = Look._(
    paper: Color(0xFF10171F),
    box: Color(0xFF2A3746),
    boxSoft: Color(0xFF1A242F),
    accent: Color(0xFF34D293),
    accentDeep: Color(0xFF28B57D),
    onAccent: Color(0xFF10171F),
    ink: Color(0xFFF2F5F8),
    inkSoft: Color(0xFFAFBDCC),
    inkFaint: Color(0xFF4F6073),
  );
}

extension LookOf on BuildContext {
  /// The look for the phone's light or dark mode.
  Look get look => MediaQuery.platformBrightnessOf(this) == Brightness.dark ? Look.dark : Look.light;
}

const kTabular = [FontFeature.tabularFigures()];

/// LINE Seed Sans TH, bundled so iOS and Android set the same letters (SIL OFL 1.1, see assets/fonts/OFL.txt).
const kFont = 'LINESeedSansTH';

/// Amiri Quran, for the Quran and surah names in Arabic (SIL OFL 1.1, see assets/fonts/AmiriQuran-OFL.txt).
const kQuranFont = 'AmiriQuran';
