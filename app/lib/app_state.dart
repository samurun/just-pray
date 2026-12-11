// Settings, location and compass heading, shared by all three tabs.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n.dart';
import 'prayer_alerts.dart';
import 'prayer_calc.dart';
import 'provinces.dart';
import 'widget_sync.dart';

enum LocationProblem { denied, servicesOff }

class AppState extends ChangeNotifier {
  AppState._(this._prefs);

  /// Prayers that can have an alert (sunrise has none), as in the Swift app.
  static const alertPrayers = [0, 2, 3, 4, 5];

  /// Choices for the early reminder, in minutes before the prayer (0 is off).
  static const reminderChoices = [0, 5, 10, 15];

  /// The furthest a prayer's time can be moved either way, in minutes.
  static const maxAdjust = 30;

  /// How far ahead alerts are set. iOS keeps at most 64, so early reminders halve it there.
  int get alertDaysAhead => reminder > 0 && defaultTargetPlatform == TargetPlatform.iOS ? 6 : 12;

  // Same keys as the Swift app's UserDefaults, read without Flutter's "flutter." prefix,
  // so settings and the last location carry over when the app is updated.
  static const _keys = {
    'method',
    'madhab',
    'notify',
    'lat',
    'lng',
    'province',
    'notify_0',
    'notify_1',
    'notify_2',
    'notify_3',
    'notify_4',
    'notify_5',
    'remind',
    'adjust_0',
    'adjust_1',
    'adjust_2',
    'adjust_3',
    'adjust_4',
    'adjust_5',
    'quran_page',
    'quran_marks',
    'quran_large',
    'quran_size',
    'quran_awake',
  };

  static Future<AppState> load() async {
    SharedPreferences.setPrefix('', allowList: _keys);
    return AppState._(await SharedPreferences.getInstance());
  }

  final SharedPreferences _prefs;
  StreamSubscription<Position>? _posSub;
  StreamSubscription<CompassEvent>? _compassSub;

  CalcMethod get method => CalcMethod.fromName(_prefs.getString('method'));
  set method(CalcMethod m) {
    _prefs.setString('method', m.name);
    _syncWidget();
    _scheduleAlerts();
    notifyListeners();
  }

  AsrMadhab get madhab => AsrMadhab.fromName(_prefs.getString('madhab'));
  set madhab(AsrMadhab m) {
    _prefs.setString('madhab', m.name);
    _syncWidget();
    _scheduleAlerts();
    notifyListeners();
  }

  bool get notify => _prefs.getBool('notify') ?? false;

  /// Switches alerts on (after asking for permission) or off. False when the phone won't allow
  /// notifications, so alerts stay off: once refused, iOS doesn't ask again, only Settings can.
  Future<bool> setNotify(bool on) async {
    final allowed = !on || await PrayerAlerts.requestPermission();
    _prefs.setBool('notify', on && allowed);
    _scheduleAlerts();
    notifyListeners();
    return allowed;
  }

  bool notifyFor(int prayer) => _prefs.getBool('notify_$prayer') ?? true;
  void setNotifyFor(int prayer, bool on) {
    _prefs.setBool('notify_$prayer', on);
    _scheduleAlerts();
    notifyListeners();
  }

  /// Minutes before each prayer to send an early reminder; 0 for none.
  int get reminder => _prefs.getInt('remind') ?? 0;
  set reminder(int minutes) {
    _prefs.setInt('remind', minutes);
    _scheduleAlerts();
    notifyListeners();
  }

  /// Minutes [prayer]'s time is moved by, to match the local mosque.
  int adjustFor(int prayer) => _prefs.getInt('adjust_$prayer') ?? 0;
  List<int> get adjustments => [for (var i = 0; i < 6; i++) adjustFor(i)];
  void setAdjust(int prayer, int minutes) => _setAdjust({prayer: minutes});
  void resetAdjust() => _setAdjust({for (final i in alertPrayers) i: 0});

  void _setAdjust(Map<int, int> minutes) {
    for (final MapEntry(:key, :value) in minutes.entries) {
      _prefs.setInt('adjust_$key', value.clamp(-maxAdjust, maxAdjust));
    }
    _syncWidget();
    _scheduleAlerts();
    notifyListeners();
  }

  /// The Quran page last read; null before the first.
  int? get quranPage => _prefs.getInt('quran_page');
  set quranPage(int? page) {
    page == null ? _prefs.remove('quran_page') : _prefs.setInt('quran_page', page);
    notifyListeners();
  }

  /// Bookmarked Quran pages, in order.
  List<int> get quranMarks =>
      [for (final p in _prefs.getStringList('quran_marks') ?? const <String>[]) ?int.tryParse(p)]..sort();
  void toggleQuranMark(int page) {
    final marks = quranMarks;
    if (!marks.remove(page)) marks.add(page);
    _prefs.setStringList('quran_marks', [for (final p in marks) '$p']);
    notifyListeners();
  }

  /// Quran pages in a chosen text size, scrolling, rather than sized to fit the screen.
  bool get quranLarge => _prefs.getBool('quran_large') ?? false;
  set quranLarge(bool on) {
    _prefs.setBool('quran_large', on);
    notifyListeners();
  }

  static const minQuranSize = 22.0, maxQuranSize = 46.0;
  double get quranSize => (_prefs.getDouble('quran_size') ?? 32).clamp(minQuranSize, maxQuranSize);
  set quranSize(double size) {
    _prefs.setDouble('quran_size', size);
    notifyListeners();
  }

  /// Whether the screen stays on while reading the Quran.
  bool get quranAwake => _prefs.getBool('quran_awake') ?? true;
  set quranAwake(bool on) {
    _prefs.setBool('quran_awake', on);
    notifyListeners();
  }

  /// The prayer times on [date]'s day, with the user's settings; null before there's a location.
  PrayerTimes? timesOn(DateTime date) {
    final c = coordinate;
    if (c == null) return null;
    return PrayerCalc.times(
      date,
      latitude: c.lat,
      longitude: c.lng,
      method: method,
      madhab: madhab,
    ).adjusted(adjustments);
  }

  S _alertText = S.forLanguage('en');
  bool _alert24h = false;

  /// The app's language and the phone's 12/24-hour setting, for the alerts' text.
  void setAlertFormat(S text, {required bool use24h}) {
    if (text.th == _alertText.th && use24h == _alert24h) return;
    _alertText = text;
    _alert24h = use24h;
    _scheduleAlerts();
  }

  bool _alertsQueued = false;
  String? _alertsSetFor;

  /// Sets the alerts again once the current burst of changes is done (start() and the language
  /// arriving on launch, say), so they're set once. Skipped when nothing they depend on has
  /// changed since the last time today; [renew] sets them regardless.
  void _scheduleAlerts({bool renew = false}) {
    if (renew) _alertsSetFor = null;
    if (_alertsQueued) return;
    _alertsQueued = true;
    scheduleMicrotask(() {
      _alertsQueued = false;
      final c = coordinate;
      final now = DateTime.now();
      final prayers = notify
          ? [
              for (final i in alertPrayers)
                if (notifyFor(i)) i,
            ]
          : const <int>[];
      final key = [
        c?.lat,
        c?.lng,
        method,
        madhab,
        prayers,
        adjustments,
        reminder,
        _alertText.th,
        _alert24h,
        now.year,
        now.month,
        now.day,
      ].join('|');
      if (key == _alertsSetFor) return;
      _alertsSetFor = key;
      PrayerAlerts.replace(
        c == null || prayers.isEmpty
            ? const []
            : PrayerAlerts.plan(
                lat: c.lat,
                lng: c.lng,
                method: method,
                madhab: madhab,
                prayers: prayers,
                days: alertDaysAhead,
                adjust: adjustments,
                remind: reminder,
                text: _alertText,
                use24h: _alert24h,
                now: now,
              ),
        text: _alertText,
      );
    });
  }

  /// Last known GPS position; kept so the app works before GPS gets a fix.
  ({double lat, double lng})? get gpsCoordinate {
    final lat = _prefs.getDouble('lat'), lng = _prefs.getDouble('lng');
    return lat == null || lng == null ? null : (lat: lat, lng: lng);
  }

  /// The province picked by hand, or null to follow the phone's location.
  Province? get chosenProvince => Province.byId(_prefs.getString('province'));
  set chosenProvince(Province? p) {
    if (p == null) {
      _prefs.remove('province');
      _asked = false; // back to the phone's location: worth asking for permission again
      start();
    } else {
      _prefs.setString('province', p.id);
    }
    _syncWidget();
    _scheduleAlerts();
    notifyListeners();
  }

  /// The Thai province times are for: the one picked by hand, else the one the phone is in (by
  /// the nearest provincial seat), or null outside Thailand.
  Province? get province {
    final chosen = chosenProvince;
    if (chosen != null) return chosen;
    final g = gpsCoordinate;
    return g == null ? null : Province.nearest(g.lat, g.lng);
  }

  /// Where times and the Qibla are worked out for: the provincial seat in Thailand, so everyone
  /// in a province sees the same times, as on a provincial timetable; elsewhere the GPS position.
  ({double lat, double lng})? get coordinate {
    final p = province;
    return p != null ? (lat: p.lat, lng: p.lng) : gpsCoordinate;
  }

  /// Where the Qibla points from: the phone itself, or the picked province when the phone's
  /// location isn't available (the last known one could be from somewhere else entirely).
  ({double lat, double lng})? get qiblaCoordinate =>
      chosenProvince != null && locationProblem != null ? coordinate : gpsCoordinate ?? coordinate;

  /// Why there is no fix yet, when there is a reason the user can act on.
  LocationProblem? locationProblem;

  /// Degrees from north the phone is facing; only meaningful when [hasHeading].
  double heading = 0;

  /// Whether the compass has reported a heading yet. False on phones without a compass,
  /// where the Qibla screen shows only the bearing instead of a made-up heading.
  bool hasHeading = false;

  /// False when the phone has no compass sensor at all.
  bool get hasCompass => FlutterCompass.events != null;

  /// Compass accuracy in degrees; negative when unknown.
  double headingAccuracy = -1;

  /// The compass needs a figure-8 calibration. Android reports only 15/30/45° (high, medium,
  /// low), and a compass at medium has been seen 20° out, so anything short of high asks for
  /// calibration there; iOS reports real degrees.
  bool get needsCalibration {
    if (!hasHeading) return false;
    final limit = defaultTargetPlatform == TargetPlatform.android ? 15 : 20;
    return headingAccuracy < 0 || headingAccuracy > limit;
  }

  bool _starting = false;
  bool _asked = false;

  /// Starts the compass and location updates. Safe to call again (the home screen does on
  /// every resume), so a permission granted in Settings or GPS switched back on is picked up.
  /// Asks for permission only the first time, so returning from the dialog can't loop it.
  Future<void> start() async {
    // On every launch and resume, so the Android widget's days of times stay current
    // and the alerts reach a full [alertDaysAhead] days ahead again.
    _syncWidget();
    _scheduleAlerts(renew: true);
    _compassSub ??= FlutterCompass.events?.listen((e) {
      final h = e.heading;
      if (h == null) return;
      heading = (h % 360 + 360) % 360;
      hasHeading = true;
      headingAccuracy = e.accuracy ?? -1;
      notifyListeners();
    });

    if (_posSub != null || _starting) return;
    _starting = true;
    try {
      _setProblem(null);
      if (!await Geolocator.isLocationServiceEnabled()) return _setProblem(LocationProblem.servicesOff);
      var p = await Geolocator.checkPermission();
      // with a province picked by hand the app works without it, so don't ask at every launch
      if (p == LocationPermission.denied && !_asked && chosenProvince == null) {
        _asked = true;
        p = await Geolocator.requestPermission();
      }
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
        return _setProblem(LocationProblem.denied);
      }
      // Prayer times need about a kilometre of accuracy. On Android, use the phone's own
      // location manager rather than Google's fused provider, which asks to send data to Google.
      final settings = defaultTargetPlatform == TargetPlatform.android
          ? AndroidSettings(accuracy: LocationAccuracy.high, distanceFilter: 500, forceLocationManager: true)
          : const LocationSettings(accuracy: LocationAccuracy.low, distanceFilter: 500);
      _posSub = Geolocator.getPositionStream(locationSettings: settings).listen(
        (pos) {
          _prefs.setDouble('lat', pos.latitude);
          _prefs.setDouble('lng', pos.longitude);
          _syncWidget();
          _scheduleAlerts();
          _setProblem(null);
          notifyListeners();
        },
        // e.g. GPS switched off while open: drop the stream so the next start() retries
        onError: (Object e) {
          _posSub?.cancel();
          _posSub = null;
          _setProblem(e is LocationServiceDisabledException ? LocationProblem.servicesOff : null);
        },
      );
    } finally {
      _starting = false;
    }
  }

  /// Hands the last location and the settings to the home-screen widget.
  void _syncWidget() {
    final c = coordinate;
    if (c == null) return;
    WidgetSync.push(lat: c.lat, lng: c.lng, method: method, madhab: madhab, adjust: adjustments);
  }

  void _setProblem(LocationProblem? p) {
    if (p == locationProblem) return;
    locationProblem = p;
    notifyListeners();
  }

  /// Opens this app's page in the phone's Settings (where notifications are allowed).
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  /// Opens the settings page that fixes [locationProblem].
  Future<bool> openFix() =>
      locationProblem == LocationProblem.servicesOff ? Geolocator.openLocationSettings() : Geolocator.openAppSettings();

  @override
  void dispose() {
    _posSub?.cancel();
    _compassSub?.cancel();
    super.dispose();
  }
}
