// Prayer times and Qibla, computed offline.
// A line-by-line port of Shared/PrayerCalc.swift; test/prayer_calc_test.dart checks it
// against answers produced by the Swift code (test/golden.json).
import 'dart:math' as math;

/// Calculation method. [legacyRaw] is the value the Swift app stored in UserDefaults.
enum CalcMethod {
  mwl('Muslim World League', 18, 17),
  singapore('สิงคโปร์/มาเลเซีย (JAKIM)', 20, 18),
  egypt('Egyptian', 19.5, 17.5),
  karachi('Karachi', 18, 18),
  ummAlQura('Umm al-Qura (มักกะฮ์)', 18.5, 0, ishaMinutes: 90),
  isna('ISNA (อเมริกาเหนือ)', 15, 15);

  const CalcMethod(this.legacyRaw, this.fajrAngle, this.ishaAngle, {this.ishaMinutes});

  final String legacyRaw;
  final double fajrAngle;
  final double ishaAngle;

  /// Isha is a fixed number of minutes after Maghrib instead of an angle.
  final double? ishaMinutes;

  static CalcMethod fromName(String? name) =>
      values.firstWhere((m) => m.name == name || m.legacyRaw == name, orElse: () => mwl);
}

/// School for the Asr shadow length.
enum AsrMadhab {
  shafii('ชาฟิอี (มาตรฐาน)', 1),
  hanafi('ฮะนะฟี', 2);

  const AsrMadhab(this.legacyRaw, this.shadowFactor);

  final String legacyRaw;
  final double shadowFactor;

  static AsrMadhab fromName(String? name) =>
      values.firstWhere((m) => m.name == name || m.legacyRaw == name, orElse: () => shafii);
}

enum Prayer { fajr, sunrise, dhuhr, asr, maghrib, isha }

class PrayerTimes {
  const PrayerTimes(this.list);

  /// Six instants in UTC, in [Prayer] order. Call `toLocal()` to display.
  final List<DateTime> list;

  /// These times moved by [minutes] each (six, in [Prayer] order), to match the local mosque.
  PrayerTimes adjusted(List<int> minutes) =>
      PrayerTimes([for (final (i, t) in list.indexed) t.add(Duration(minutes: minutes[i]))]);

  DateTime operator [](Prayer p) => list[p.index];
  DateTime get fajr => list[0];
  DateTime get sunrise => list[1];
  DateTime get dhuhr => list[2];
  DateTime get asr => list[3];
  DateTime get maghrib => list[4];
  DateTime get isha => list[5];
}

class PrayerCalc {
  PrayerCalc._();

  static const double _kaabaLat = 21.4225;
  static const double _kaabaLng = 39.8262;

  static double _rad(double d) => d * math.pi / 180;
  static double _deg(double r) => r * 180 / math.pi;
  static double _fixAngle(double a) {
    final x = a.remainder(360);
    return x < 0 ? x + 360 : x;
  }

  static double _fixHour(double h) {
    final x = h.remainder(24);
    return x < 0 ? x + 24 : x;
  }

  /// Sun declination (degrees) and equation of time (hours).
  static ({double dec, double eqt}) _sunPosition(double jd) {
    final d = jd - 2451545.0;
    final g = _fixAngle(357.529 + 0.98560028 * d);
    final q = _fixAngle(280.459 + 0.98564736 * d);
    final l = _fixAngle(q + 1.915 * math.sin(_rad(g)) + 0.020 * math.sin(_rad(2 * g)));
    final e = 23.439 - 0.00000036 * d;
    final ra = _fixHour(_deg(math.atan2(math.cos(_rad(e)) * math.sin(_rad(l)), math.cos(_rad(l)))) / 15);
    final dec = _deg(math.asin(math.sin(_rad(e)) * math.sin(_rad(l))));
    var eqt = q / 15 - ra;
    eqt -= 24 * (eqt / 24).roundToDouble();
    return (dec: dec, eqt: eqt);
  }

  static double _julianDate(int year, int month, int day) {
    var y = year, m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y ~/ 100).toDouble();
    final b = 2 - a + (a / 4).floorToDouble();
    return (365.25 * (y + 4716)).floorToDouble() + (30.6001 * (m + 1)).floorToDouble() + day + b - 1524.5;
  }

  /// Times for the calendar day that [date] falls on at [utcOffset]
  /// (defaults to the device's offset at [date]).
  static PrayerTimes times(
    DateTime date, {
    required double latitude,
    required double longitude,
    Duration? utcOffset,
    CalcMethod method = CalcMethod.mwl,
    AsrMadhab madhab = AsrMadhab.shafii,
  }) {
    final lat = latitude, lng = longitude;
    final offset = utcOffset ?? date.toLocal().timeZoneOffset;
    final local = date.toUtc().add(offset); // wall-clock fields read as UTC
    final jd = _julianDate(local.year, local.month, local.day) - lng / (15 * 24);
    final tz = offset.inSeconds / 3600;

    double midDay(double t) => _fixHour(12 - _sunPosition(jd + t).eqt);
    double sunAngleTime(double angle, double t, {required bool ccw}) {
      final dec = _sunPosition(jd + t).dec;
      final noon = midDay(t);
      final v =
          (-math.sin(_rad(angle)) - math.sin(_rad(dec)) * math.sin(_rad(lat))) /
          (math.cos(_rad(dec)) * math.cos(_rad(lat)));
      final h = _deg(math.acos(math.min(1.0, math.max(-1.0, v)))) / 15;
      return noon + (ccw ? -h : h);
    }

    double asrTime(double factor, double t) {
      final dec = _sunPosition(jd + t).dec;
      final angle = -_deg(math.atan(1 / (factor + math.tan(_rad((lat - dec).abs())))));
      return sunAngleTime(angle, t, ccw: false);
    }

    // Rough first guess, then refine.
    var t = [5.0, 6, 12, 13, 18, 18].map((h) => h / 24).toList();
    var r = List<double>.filled(6, 0);
    for (var i = 0; i < 2; i++) {
      r[0] = sunAngleTime(method.fajrAngle, t[0], ccw: true);
      r[1] = sunAngleTime(0.833, t[1], ccw: true);
      r[2] = midDay(t[2]);
      r[3] = asrTime(madhab.shadowFactor, t[3]);
      r[4] = sunAngleTime(0.833, t[4], ccw: false);
      r[5] = method.ishaMinutes == null ? sunAngleTime(method.ishaAngle, t[5], ccw: false) : r[4];
      t = r.map((x) => x / 24).toList();
    }
    // Solar time at this longitude -> local clock time.
    r = r.map((x) => x + tz - lng / 15).toList();
    final ishaMinutes = method.ishaMinutes;
    if (ishaMinutes != null) r[5] = r[4] + ishaMinutes / 60;
    r[2] += 1.0 / 60; // Dhuhr: one minute after the zenith, by custom

    final startOfDay = DateTime.utc(local.year, local.month, local.day).subtract(offset);
    return PrayerTimes([for (final x in r) startOfDay.add(Duration(seconds: (x * 3600).round()))]);
  }

  /// Qibla direction in degrees clockwise from true north.
  static double qiblaBearing(double latitude, double longitude) {
    final kLat = _rad(_kaabaLat), kLng = _rad(_kaabaLng);
    final lat = _rad(latitude), dLng = kLng - _rad(longitude);
    final b = math.atan2(math.sin(dLng), math.cos(lat) * math.tan(kLat) - math.sin(lat) * math.cos(dLng));
    return _fixAngle(_deg(b));
  }

  /// Great-circle distance to the Kaaba in km.
  static double distanceToKaaba(double latitude, double longitude) {
    const r = 6371.0;
    final p1 = _rad(latitude), p2 = _rad(_kaabaLat);
    final dp = p2 - p1, dl = _rad(_kaabaLng - longitude);
    final a = math.sin(dp / 2) * math.sin(dp / 2) + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) * math.sin(dl / 2);
    return 2 * r * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }
}
