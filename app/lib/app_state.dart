// Settings, location and compass heading, shared by all three tabs.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'prayer_calc.dart';
import 'provinces.dart';
import 'widget_sync.dart';

enum LocationProblem { denied, servicesOff }

class AppState extends ChangeNotifier {
  AppState._(this._prefs);

  /// Prayers that can have an alert (sunrise has none), as in the Swift app.
  static const alertPrayers = [0, 2, 3, 4, 5];
  static const alertDaysAhead = 12;

  /// Off until scheduling is ported from the Swift app; until then settings don't offer alerts
  /// they can't deliver. The saved notify / notify_N values are kept for when it lands.
  static const alertsAvailable = false;

  // Same keys as the Swift app's UserDefaults, read without Flutter's "flutter." prefix,
  // so settings and the last location carry over when the app is updated.
  static const _keys = {
    'method',
    'madhab',
    'notify',
    'lat',
    'lng',
    'notify_0',
    'notify_1',
    'notify_2',
    'notify_3',
    'notify_4',
    'notify_5',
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
    notifyListeners();
  }

  AsrMadhab get madhab => AsrMadhab.fromName(_prefs.getString('madhab'));
  set madhab(AsrMadhab m) {
    _prefs.setString('madhab', m.name);
    _syncWidget();
    notifyListeners();
  }

  bool get notify => _prefs.getBool('notify') ?? false;
  set notify(bool on) {
    _prefs.setBool('notify', on);
    notifyListeners();
  }

  bool notifyFor(int prayer) => _prefs.getBool('notify_$prayer') ?? true;
  void setNotifyFor(int prayer, bool on) {
    _prefs.setBool('notify_$prayer', on);
    notifyListeners();
  }

  /// Last known GPS position; kept so the app works before GPS gets a fix.
  ({double lat, double lng})? get gpsCoordinate {
    final lat = _prefs.getDouble('lat'), lng = _prefs.getDouble('lng');
    return lat == null || lng == null ? null : (lat: lat, lng: lng);
  }

  /// The Thai province the phone is in (by the nearest provincial seat), or null outside Thailand.
  Province? get province {
    final g = gpsCoordinate;
    return g == null ? null : Province.nearest(g.lat, g.lng);
  }

  /// Where times and the Qibla are worked out for: the provincial seat in Thailand, so everyone
  /// in a province sees the same times, as on a provincial timetable; elsewhere the GPS position.
  ({double lat, double lng})? get coordinate {
    final p = province;
    return p != null ? (lat: p.lat, lng: p.lng) : gpsCoordinate;
  }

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
    // On every launch and resume, so the Android widget's days of times stay current.
    _syncWidget();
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
      if (p == LocationPermission.denied && !_asked) {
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
    WidgetSync.push(lat: c.lat, lng: c.lng, method: method, madhab: madhab);
  }

  void _setProblem(LocationProblem? p) {
    if (p == locationProblem) return;
    locationProblem = p;
    notifyListeners();
  }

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
