// The app's look: the background is the sky of the current part of the day.
import 'package:cupertino_ui/cupertino_ui.dart';

import 'prayer_calc.dart';

/// Parts of the day, from the prayer times.
enum Period { night, fajr, morning, dhuhr, asr, maghrib }

class Sky {
  const Sky(this.top, this.bottom, this.glow);

  final Color top, bottom;

  /// Light tint for highlights on this sky.
  final Color glow;

  static const _skies = {
    Period.night: Sky(Color(0xFF060A1C), Color(0xFF151C42), Color(0xFFAFA9EC)),
    Period.fajr: Sky(Color(0xFF17163F), Color(0xFF4B3F8E), Color(0xFFCECBF6)),
    Period.morning: Sky(Color(0xFF0A3550), Color(0xFF2A7896), Color(0xFFB5E6F4)),
    Period.dhuhr: Sky(Color(0xFF06454F), Color(0xFF16807D), Color(0xFF9FE1CB)),
    Period.asr: Sky(Color(0xFF4A2D08), Color(0xFFA0641C), Color(0xFFFAC775)),
    Period.maghrib: Sky(Color(0xFF3E1230), Color(0xFFB0465A), Color(0xFFF5C4B3)),
  };

  static Sky of(Period p) => _skies[p]!;

  static Period periodAt(DateTime now, PrayerTimes t) {
    if (now.isBefore(t.fajr)) return Period.night;
    if (now.isBefore(t.sunrise)) return Period.fajr;
    if (now.isBefore(t.dhuhr)) return Period.morning;
    if (now.isBefore(t.asr)) return Period.dhuhr;
    if (now.isBefore(t.maghrib)) return Period.asr;
    if (now.isBefore(t.isha)) return Period.maghrib;
    return Period.night;
  }
}

/// Text colours on any sky.
const kInk = Color(0xFFFFFFFF);
const kInkSoft = Color(0xA6FFFFFF);
const kInkFaint = Color(0x40FFFFFF);
const kLine = Color(0x26FFFFFF);
const kAligned = Color(0xFF5DE0A6);
const kWarn = Color(0xFFFFC46B);

/// Colour of each prayer on the dial, in [Prayer] order (sunrise has none).
const kPrayerColors = [
  Color(0xFF9D95F5), // fajr
  Color(0x00000000), // sunrise
  Color(0xFF6FD8B8), // dhuhr
  Color(0xFFFAC775), // asr
  Color(0xFFF59A86), // maghrib
  Color(0xFF6A78E8), // isha
];

const kTabular = [FontFeature.tabularFigures()];

/// LINE Seed Sans TH, bundled so iOS and Android set the same letters (SIL OFL 1.1, see assets/fonts/OFL.txt).
const kFont = 'LINESeedSansTH';
