// Prayer alerts as local notifications: set on the phone ahead of time, so they arrive with the
// app closed and offline. iOS keeps at most 64 pending, so they're set 12 days ahead
// (5 prayers × 12 = 60; half that with early reminders) and set again each time the app opens
// or a setting changes.
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'l10n.dart';
import 'prayer_calc.dart';

/// One alert to set: when, and what it says.
typedef PlannedAlert = ({int id, DateTime at, String title, String body});

class PrayerAlerts {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static bool get supported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android);

  /// The alerts for [days] days from the start of [now]'s day, for the [prayers] switched on,
  /// leaving out times already past. Each comes at the start of its minute. [adjust] moves the
  /// times, and [remind] (minutes, 0 for none) adds a reminder that long before each. Ids are
  /// day × 10 + prayer, plus 1000 for reminders, so they stay unique.
  static List<PlannedAlert> plan({
    required double lat,
    required double lng,
    required CalcMethod method,
    required AsrMadhab madhab,
    required Iterable<int> prayers,
    required int days,
    required S text,
    List<int> adjust = const [0, 0, 0, 0, 0, 0],
    int remind = 0,
    bool use24h = false,
    DateTime? now,
  }) {
    final n = now ?? DateTime.now();
    final early = Duration(minutes: remind);
    return [
      for (var d = 0; d < days; d++)
        for (final (i, t) in PrayerCalc.times(
          DateTime(n.year, n.month, n.day + d, 12),
          latitude: lat,
          longitude: lng,
          method: method,
          madhab: madhab,
        ).adjusted(adjust).list.indexed)
          if (prayers.contains(i)) ...[
            if (remind > 0 && _toMinute(t).subtract(early).isAfter(n))
              (
                id: 1000 + d * 10 + i,
                at: _toMinute(t).subtract(early),
                title: text.reminderTitle(i, remind),
                body: text.alertBody(t, use24h: use24h),
              ),
            if (_toMinute(t).isAfter(n))
              (id: d * 10 + i, at: _toMinute(t), title: text.alertTitle(i), body: text.alertBody(t, use24h: use24h)),
          ],
    ];
  }

  /// The start of the minute the app shows for [t] (it drops the seconds), so the alert comes
  /// as the clock reaches the time on screen, as the Swift app's did.
  static DateTime _toMinute(DateTime t) =>
      t.subtract(Duration(seconds: t.second, milliseconds: t.millisecond, microseconds: t.microsecond));

  static Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        // Permission is asked for when alerts are switched on, not at launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  /// Asks to show notifications; true when allowed.
  static Future<bool> requestPermission() async {
    if (!supported) return false;
    try {
      await _init();
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) return await ios.requestPermissions(alert: true, sound: true, badge: true) ?? false;
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final allowed = await android?.requestNotificationsPermission() ?? false;
      // Android 14+ doesn't grant exact alarms to new installs: open "Alarms & reminders" so
      // alerts come on the minute. Refusing it still leaves alerts on, just inexact. The app sets
      // the alerts again when it comes back to the front, so a grant there takes effect at once.
      if (allowed && android != null && !(await android.canScheduleExactNotifications() ?? true)) {
        await android.requestExactAlarmsPermission();
      }
      return allowed;
    } catch (e) {
      debugPrint('alert permission failed: $e');
      return false;
    }
  }

  /// [channel] is the name Android shows for these alerts in the app's notification settings.
  static NotificationDetails _details(String channel) => NotificationDetails(
    android: AndroidNotificationDetails(
      'prayer_times',
      channel,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
    ),
    iOS: const DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
    ),
  );

  static int _run = 0;

  /// Clears every pending alert and sets [alerts] (none when alerts are off).
  /// A newer call stops an older one still setting its alerts, so none of those are left behind.
  static Future<void> replace(List<PlannedAlert> alerts, {required S text}) async {
    if (!supported) return;
    final run = ++_run;
    try {
      await _init();
      if (run != _run) return;
      await _plugin.cancelAllPendingNotifications();
      // Exact alarms (SCHEDULE_EXACT_ALARM, granted in "Alarms & reminders") so the alert comes on the minute, not
      // whenever Android next batches alarms; inexact if a phone has taken that away.
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final exact = await android?.canScheduleExactNotifications() ?? true;
      final details = _details(text.prayerTimes);
      for (final a in alerts) {
        if (run != _run) return;
        await _plugin.zonedSchedule(
          id: a.id,
          // An absolute instant, so the phone's own time zone needs no lookup.
          scheduledDate: tz.TZDateTime.from(a.at, tz.UTC),
          notificationDetails: details,
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          title: a.title,
          body: a.body,
        );
      }
    } catch (e) {
      // No plugin side (tests) or the system refused: the rest of the app works the same.
      debugPrint('alerts not set: $e');
    }
  }
}
