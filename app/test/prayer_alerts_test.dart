import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_pray/l10n.dart';
import 'package:just_pray/prayer_alerts.dart';
import 'package:just_pray/prayer_calc.dart';

void main() {
  setUpAll(() => initializeDateFormatting());

  List<PlannedAlert> plan({
    Iterable<int> prayers = const [0, 2, 3, 4, 5],
    DateTime? now,
    String lang = 'th',
    int days = 12,
    int remind = 0,
    List<int> adjust = const [0, 0, 0, 0, 0, 0],
  }) => PrayerAlerts.plan(
    lat: 6.5411,
    lng: 101.2804,
    method: CalcMethod.values.first,
    madhab: AsrMadhab.shafii,
    prayers: prayers,
    days: days,
    remind: remind,
    adjust: adjust,
    text: S.forLanguage(lang),
    now: now ?? DateTime(2026, 12, 8, 0, 1),
  );

  test('12 days of 5 prayers fit under the 64 pending alerts iOS keeps', () {
    final a = plan();
    expect(a.length, 60);
    expect(a.map((e) => e.id).toSet().length, 60);
  });

  test('times already past today are left out', () {
    final now = DateTime(2026, 12, 8, 14);
    final a = plan(now: now);
    expect(a.every((e) => e.at.isAfter(now)), isTrue);
    expect(a.length, lessThan(60));
    expect(a.length, greaterThanOrEqualTo(55));
  });

  test('only the prayers switched on, never sunrise', () {
    final a = plan(prayers: [0, 4]);
    expect(a.length, 24);
    expect(a.map((e) => e.id % 10).toSet(), {0, 4});
    expect(plan(prayers: []).isEmpty, isTrue);
  });

  test('text as in the Swift app, in the app language', () {
    final th = plan(prayers: [4]).first;
    expect(th.title, 'ถึงเวลาละหมาดมัฆริบ');
    expect(th.body, matches(RegExp(r'^เวลา \d{1,2}:\d\d น\.$')));
    final en = plan(prayers: [0], lang: 'en').first;
    expect(en.title, 'Time for Fajr');
    expect(en.body, matches(RegExp(r'^At \d{1,2}:\d\d\s?AM$')));
  });

  test('alerts come at the start of the minute the app shows', () {
    expect(plan().every((e) => e.at.second == 0 && e.at.millisecond == 0), isTrue);
  });

  test('early reminders: one before each alert, under the iOS limit at 6 days', () {
    final a = plan(days: 6, remind: 10);
    expect(a.length, 60);
    expect(a.map((e) => e.id).toSet().length, 60);
    for (var i = 0; i < a.length; i += 2) {
      expect(a[i + 1].at.difference(a[i].at), const Duration(minutes: 10));
      expect(a[i].body, a[i + 1].body); // both give the prayer's own time
    }
    expect(plan(prayers: [4], remind: 10, lang: 'en').first.title, 'Maghrib in 10 minutes');
    expect(plan(prayers: [4], remind: 10).first.title, 'อีก 10 นาที ถึงเวลามัฆริบ');
  });

  test('a reminder already past is left out, its prayer kept', () {
    final at = plan(prayers: [4]).first.at;
    final a = plan(prayers: [4], remind: 10, now: at.subtract(const Duration(minutes: 5)));
    expect(a.first.at, at);
  });

  test('adjusted times move the alerts', () {
    final moved = plan(prayers: [4], adjust: [0, 0, 0, 0, 3, 0]).first.at;
    expect(moved.difference(plan(prayers: [4]).first.at), const Duration(minutes: 3));
  });

  test('alerts are in time order', () {
    final a = plan(remind: 15);
    for (var i = 1; i < a.length; i++) {
      expect(a[i].at.isAfter(a[i - 1].at), isTrue);
    }
  });
}
