// The whole app on one screen: the sky, the dial, and the day's times underneath.
import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';

import 'app_state.dart';
import 'dial.dart';
import 'l10n.dart';
import 'prayer_calc.dart';
import 'settings_sheet.dart';
import 'sky.dart';

enum Mode { times, qibla }

/// Height of the area under the toggle: enough for the Qibla readout with its calibration hint.
const double kBottomHeight = 190;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.state});
  final AppState state;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late final Timer _tick;
  DateTime _now = DateTime.now();
  Mode _mode = Mode.times;
  bool _wasAligned = false;

  // heading without the 359° → 0° jump, so the compass always turns the short way
  double _heading = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.state.start();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.state.setAlertFormat(S.of(context), use24h: MediaQuery.alwaysUse24HourFormatOf(context));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick.cancel();
    super.dispose();
  }

  // back from Settings (permission granted, GPS switched on): try again
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) widget.state.start();
  }

  void _setMode(Mode m) {
    if (m == _mode) return;
    HapticFeedback.selectionClick();
    setState(() => _mode = m);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final st = widget.state;
        final q = st.qiblaCoordinate;
        final times = st.timesOn(_now);
        final sky = Sky.of(times == null ? Period.night : Sky.periodAt(_now, times));
        final delta = ((st.heading - _heading) % 360 + 540) % 360 - 180;
        _heading += delta;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: AnimatedContainer(
            duration: const Duration(seconds: 2),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [sky.top, sky.bottom],
              ),
            ),
            child: SafeArea(
              child: DefaultTextStyle(
                style: const TextStyle(fontFamily: kFont, color: kInk, fontSize: 15, decoration: TextDecoration.none),
                child: times == null || q == null
                    ? _finding(context)
                    // the Qibla from where the phone really is; times from the province
                    : _body(context, sky, times, q.lat, q.lng),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _finding(BuildContext context) {
    final s = S.of(context);
    final problem = widget.state.locationProblem;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              problem == null ? CupertinoIcons.location_circle : CupertinoIcons.location_slash,
              size: 56,
              color: kInkSoft,
            ),
            const SizedBox(height: 14),
            Text(
              problem == null ? s.findingLocation : s.noLocation,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              switch (problem) {
                null => s.gpsNoInternet,
                LocationProblem.denied => s.locationDenied,
                LocationProblem.servicesOff => s.locationOff,
              },
              textAlign: TextAlign.center,
              style: const TextStyle(color: kInkSoft, height: 1.4),
            ),
            if (problem != null) ...[
              const SizedBox(height: 20),
              CupertinoButton(
                color: kInk,
                borderRadius: BorderRadius.circular(22),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                onPressed: widget.state.openFix,
                child: Text(
                  s.openSettings,
                  style: const TextStyle(fontFamily: kFont, color: Color(0xFF151C42), fontWeight: FontWeight.w700),
                ),
              ),
            ],
            const SizedBox(height: 12),
            CupertinoButton(
              onPressed: () => showProvinceSheet(context, widget.state, Sky.of(Period.night)),
              child: Text(
                s.chooseProvince,
                style: const TextStyle(fontFamily: kFont, color: kInk, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, Sky sky, PrayerTimes times, double lat, double lng) {
    final s = S.of(context);
    final st = widget.state;
    final qibla = PrayerCalc.qiblaBearing(lat, lng);
    final diff = (qibla - st.heading + 540) % 360 - 180;
    // without a heading (no compass, or none read yet) there is nothing to align
    final aligned = st.hasHeading && diff.abs() < 3;
    if (_mode == Mode.qibla && aligned && !_wasAligned) HapticFeedback.mediumImpact();
    _wasAligned = aligned;

    final header = _Header(
      date: s.shortDate(_now),
      hijri: () {
        final h = HijriCalendar.fromDate(_now);
        return s.hijri(h.hDay, h.hMonth, h.hYear);
      }(),
      place: st.province?.name(thai: s.th),
      onSettings: () => showSettingsSheet(context, st, sky),
    );

    final dial = _Dial(
      mode: _mode,
      times: times,
      now: _now,
      heading: _heading,
      qibla: qibla,
      aligned: aligned,
      accent: sky.glow,
      // heading and turn hint sit below the compass
      center: _mode == Mode.times
          ? _TimesCenter(times: times, now: _now, sky: sky, state: st)
          : const SizedBox.shrink(key: ValueKey('qe')),
    );

    final toggle = _ModeToggle(mode: _mode, sky: sky, onChanged: _setMode);

    // The area under the toggle is the same height in both modes and its content sits at the
    // bottom, so switching modes never moves the dial or the toggle.
    final bottom = AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      layoutBuilder: (current, previous) => Stack(alignment: Alignment.bottomCenter, children: [...previous, ?current]),
      child: _mode == Mode.times
          ? _TimesStrip(key: const ValueKey('t'), times: times, now: _now, sky: sky)
          : _QiblaStrip(
              key: const ValueKey('q'),
              heading: _QiblaCenter(
                heading: st.hasHeading ? st.heading : null,
                diff: diff,
                aligned: aligned,
                hint: st.hasHeading ? null : (st.hasCompass ? s.waitingCompass : s.noCompass(qibla.round())),
              ),
              qibla: qibla,
              distance: PrayerCalc.distanceToKaaba(lat, lng).round(),
              calibrate: st.needsCalibration,
            ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth > box.maxHeight && box.maxWidth >= 600;
        if (wide) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Row(
              children: [
                Expanded(child: Center(child: dial)),
                const SizedBox(width: 32),
                SizedBox(
                  width: 380,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      header,
                      const SizedBox(height: 28),
                      toggle,
                      const SizedBox(height: 20),
                      SizedBox(height: kBottomHeight, child: bottom),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            children: [
              header,
              // dial and toggle as one group, centred in the space between header and times
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: dial),
                      const SizedBox(height: 24),
                      toggle,
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(height: kBottomHeight, child: bottom),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.date, required this.hijri, required this.onSettings, this.place});
  final String date, hijri;

  /// The province the times are for, when in Thailand.
  final String? place;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(date, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(hijri, style: const TextStyle(fontSize: 13, color: kInkSoft)),
            if (place != null) ...[
              const SizedBox(height: 4),
              Semantics(
                label: S.of(context).timesFor(place!),
                excludeSemantics: true,
                child: Row(
                  children: [
                    const Icon(CupertinoIcons.location_solid, size: 12, color: kInkSoft),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        place!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: kInkSoft),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      Semantics(
        button: true,
        label: S.of(context).settings,
        child: GestureDetector(
          onTap: onSettings,
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x1FFFFFFF)),
            child: const Icon(CupertinoIcons.slider_horizontal_3, size: 20, color: kInk),
          ),
        ),
      ),
    ],
  );
}

class _Dial extends StatelessWidget {
  const _Dial({
    required this.mode,
    required this.times,
    required this.now,
    required this.heading,
    required this.qibla,
    required this.aligned,
    required this.accent,
    required this.center,
  });

  final Mode mode;
  final Color accent;
  final PrayerTimes times;
  final DateTime now;
  final double heading, qibla;
  final bool aligned;
  final Widget center;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400, maxHeight: 400),
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 500),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                // fill the dial's square, so the painters get its full size
                layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: RotationTransition(
                    turns: Tween(begin: mode == Mode.qibla ? -0.08 : 0.08, end: 0.0).animate(a),
                    child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(a), child: child),
                  ),
                ),
                child: mode == Mode.times
                    ? CustomPaint(
                        key: const ValueKey('time'),
                        painter: TimeDialPainter(times: times, now: now, labels: s.prayerShort, scaler: scaler),
                      )
                    : TweenAnimationBuilder<double>(
                        key: const ValueKey('qibla'),
                        tween: Tween(begin: heading, end: heading),
                        duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                        builder: (context, h, _) => CustomPaint(
                          painter: QiblaDialPainter(
                            heading: h,
                            qibla: qibla,
                            aligned: aligned,
                            accent: accent,
                            scaler: scaler,
                          ),
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(70),
              child: AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: center),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimesCenter extends StatelessWidget {
  const _TimesCenter({required this.times, required this.now, required this.sky, required this.state});
  final PrayerTimes times;
  final DateTime now;
  final Sky sky;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    final list = times.list;
    final nextIdx = const [0, 2, 3, 4, 5].where((i) => list[i].isAfter(now)).firstOrNull;
    final next = nextIdx != null ? list[nextIdx] : state.timesOn(now.add(const Duration(days: 1)))!.fajr;
    final name = s.prayerShort[nextIdx ?? 0];
    final countdown = s.countdown(next.difference(now));
    return Semantics(
      key: const ValueKey('tc'),
      label: '${s.next} $name',
      value: '${s.time(next, use24h: use24h)}, $countdown',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${s.next} · $name',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kPrayerColors[nextIdx ?? 0]),
            ),
            Builder(
              builder: (context) {
                final t = s.timeParts(next, use24h: use24h);
                return Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: t.clock),
                      // AM/PM small beside the digits, so the time stays clear of the dial
                      if (t.period != null)
                        TextSpan(
                          text: ' ${t.period}',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w400, color: kInkSoft),
                        ),
                    ],
                  ),
                  style: const TextStyle(
                    fontSize: 60,
                    fontWeight: FontWeight.w100,
                    height: 1.1,
                    fontFeatures: kTabular,
                  ),
                );
              },
            ),
            Text(
              countdown,
              style: const TextStyle(fontSize: 15, color: kInkSoft, fontFeatures: kTabular),
            ),
          ],
        ),
      ),
    );
  }
}

class _QiblaCenter extends StatelessWidget {
  const _QiblaCenter({required this.heading, required this.diff, required this.aligned, this.hint});

  /// Null when there is no compass reading; [hint] then says why, instead of a turn instruction.
  final double? heading;
  final double diff;
  final bool aligned;
  final String? hint;

  static String _direction(double h) => const ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'][((h + 22.5) ~/ 45) % 8];

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final turn = diff.abs().toInt();
    final instruction = hint ?? (aligned ? s.facingQibla : (diff > 0 ? s.turnRight(turn) : s.turnLeft(turn)));
    final h = heading;
    return Semantics(
      key: const ValueKey('qc'),
      label: s.qiblaCompass,
      value: instruction,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              h == null ? '–' : '${h.round() % 360}° ${_direction(h)}',
              style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w100, fontFeatures: kTabular),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hint != null
                      ? CupertinoIcons.compass
                      : aligned
                      ? CupertinoIcons.checkmark_circle_fill
                      : (diff > 0 ? CupertinoIcons.arrow_clockwise : CupertinoIcons.arrow_counterclockwise),
                  size: 17,
                  color: aligned ? kAligned : kInkSoft,
                ),
                const SizedBox(width: 6),
                Text(
                  instruction,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: aligned ? kAligned : kInkSoft),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.mode, required this.sky, required this.onChanged});
  final Mode mode;
  final Sky sky;
  final ValueChanged<Mode> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    Widget item(Mode m, IconData icon, String label) => Expanded(
      child: Semantics(
        button: true,
        selected: mode == m,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(m),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: mode == m ? sky.top : kInkSoft),
              const SizedBox(width: 6),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: TextStyle(
                  fontFamily: kFont,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: mode == m ? sky.top : kInkSoft,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
    return Container(
      width: 260,
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: const Color(0x1FFFFFFF), borderRadius: BorderRadius.circular(23)),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: mode == Mode.times ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(color: kInk, borderRadius: BorderRadius.circular(19)),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                item(Mode.times, CupertinoIcons.clock, s.times),
                item(Mode.qibla, CupertinoIcons.location_north_fill, s.qibla),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimesStrip extends StatelessWidget {
  const _TimesStrip({super.key, required this.times, required this.now, required this.sky});
  final PrayerTimes times;
  final DateTime now;
  final Sky sky;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    final list = times.list;
    final nextIdx = const [0, 2, 3, 4, 5].where((i) => list[i].isAfter(now)).firstOrNull;
    return Row(
      children: [
        for (var i = 0; i < 6; i++)
          Expanded(
            child: Builder(
              builder: (context) {
                final isNext = i == nextIdx;
                final passed = !list[i].isAfter(now);
                final color = isNext ? kInk : (passed ? kInkFaint : kInkSoft);
                return Semantics(
                  label: s.prayerNames[i],
                  value: s.time(list[i], use24h: use24h),
                  excludeSemantics: true,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isNext ? const Color(0x24FFFFFF) : null,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == 1 ? kInkFaint : kPrayerColors[i].withValues(alpha: passed && !isNext ? 0.4 : 1),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.prayerShort[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: color),
                        ),
                        const SizedBox(height: 2),
                        Builder(
                          builder: (context) {
                            final t = s.timeParts(list[i], use24h: use24h);
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    t.clock,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: isNext ? FontWeight.w700 : FontWeight.w400,
                                      color: color,
                                      fontFeatures: kTabular,
                                    ),
                                  ),
                                ),
                                // AM/PM on its own small line, so six times fit across a phone
                                if (t.period != null)
                                  Text(t.period!, style: TextStyle(fontSize: 10, color: color, letterSpacing: 0.5)),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _QiblaStrip extends StatelessWidget {
  const _QiblaStrip({
    super.key,
    required this.heading,
    required this.qibla,
    required this.distance,
    required this.calibrate,
  });
  final Widget heading;
  final double qibla;
  final int distance;
  final bool calibrate;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    Widget stat(String title, String value) => Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, color: kInkSoft)),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, fontFeatures: kTabular),
          ),
        ],
      ),
    );
    // fills the fixed bottom area; when the calibrate note needs room (or text is large)
    // the heading scales down instead of the strip overflowing
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Flexible(child: heading),
        const SizedBox(height: 16),
        Row(
          children: [
            stat(s.qibla, '${qibla.round()}°'),
            Container(width: 0.5, height: 34, color: kLine),
            stat(s.distance, s.km(distance)),
          ],
        ),
        if (calibrate) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(CupertinoIcons.exclamationmark_triangle_fill, size: 13, color: kWarn),
              const SizedBox(width: 6),
              Flexible(
                child: Text(s.calibrate, style: const TextStyle(fontSize: 12, color: kWarn)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
