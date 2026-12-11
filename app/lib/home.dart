// The whole app on one screen: the next time or the Qibla arrow, huge, over the rest; or the Quran.
import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';

import 'app_state.dart';
import 'hero.dart';
import 'l10n.dart';
import 'look.dart';
import 'prayer_calc.dart';
import 'quran_home.dart';
import 'settings_sheet.dart';

enum Mode { times, qibla, quran }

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

  // one of each, so the buttons slide between modes and the Quran isn't rebuilt with the compass
  final _toggleKey = GlobalKey();
  late final _quran = QuranHome(state: widget.state);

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
        final delta = ((st.heading - _heading) % 360 + 540) % 360 - 180;
        _heading += delta;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: MediaQuery.platformBrightnessOf(context) == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: ColoredBox(
            color: context.look.paper,
            child: DefaultTextStyle(
              style: TextStyle(
                fontFamily: kFont,
                color: context.look.ink,
                fontSize: 15,
                decoration: TextDecoration.none,
              ),
              child: _mode == Mode.quran
                  ? _withToggle(_quran, over: true)
                  : times == null || q == null
                  ? _withToggle(SafeArea(bottom: false, child: _finding(context)))
                  // the Qibla from where the phone really is; times from the province
                  : _body(context, times, q.lat, q.lng),
            ),
          ),
        );
      },
    );
  }

  Widget _toggle({bool lit = false}) => _ModeToggle(key: _toggleKey, mode: _mode, lit: lit, onChanged: _setMode);

  /// [child] with only the buttons under it, or [over] its foot.
  Widget _withToggle(Widget child, {bool over = false}) {
    final bottom = MediaQuery.paddingOf(context).bottom + 12;
    final paper = context.look.paper;
    final foot = Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(12, over ? 36 : 12, 12, math.max(24, bottom)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [paper.withValues(alpha: 0), paper],
          stops: const [0, 0.4],
        ),
      ),
      child: Center(heightFactor: 1, child: _toggle()),
    );
    return over
        ? Stack(
            children: [
              Positioned.fill(child: child),
              Positioned(left: 0, right: 0, bottom: 0, child: foot),
            ],
          )
        : Column(
            children: [
              Expanded(child: child),
              foot,
            ],
          );
  }

  Widget _finding(BuildContext context) {
    final s = S.of(context);
    final problem = widget.state.locationProblem;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              problem == null ? CupertinoIcons.location_circle : CupertinoIcons.location_slash,
              size: 56,
              color: context.look.inkSoft,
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
              style: TextStyle(color: context.look.inkSoft, height: 1.4),
            ),
            if (problem != null) ...[
              const SizedBox(height: 20),
              CupertinoButton(
                color: context.look.accent,
                borderRadius: BorderRadius.circular(22),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                onPressed: widget.state.openFix,
                child: Text(
                  s.openSettings,
                  style: TextStyle(fontFamily: kFont, color: context.look.onAccent, fontWeight: FontWeight.w700),
                ),
              ),
            ],
            const SizedBox(height: 12),
            CupertinoButton(
              onPressed: () => showProvinceSheet(context, widget.state),
              child: Text(
                s.chooseProvince,
                style: TextStyle(fontFamily: kFont, color: context.look.accent, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The next prayer, and how far through the wait for it we are (0 to 1).
  ({int prayer, DateTime at, double progress}) _next(PrayerTimes today) {
    const order = [0, 2, 3, 4, 5];
    final list = today.list;
    final i = order.where((i) => list[i].isAfter(_now)).firstOrNull;
    final at = i != null ? list[i] : widget.state.timesOn(_now.add(const Duration(days: 1)))!.fajr;
    final since =
        order.reversed.map((i) => list[i]).where((t) => !t.isAfter(_now)).firstOrNull ??
        widget.state.timesOn(_now.subtract(const Duration(days: 1)))!.list[5];
    return (prayer: i ?? 0, at: at, progress: _now.difference(since).inSeconds / at.difference(since).inSeconds);
  }

  Widget _body(BuildContext context, PrayerTimes times, double lat, double lng) {
    final s = S.of(context);
    final st = widget.state;
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final qibla = PrayerCalc.qiblaBearing(lat, lng);
    final diff = (qibla - st.heading + 540) % 360 - 180;
    // without a heading (no compass, or none read yet) there is nothing to align
    final aligned = st.hasHeading && diff.abs() < 3;
    if (_mode == Mode.qibla && aligned && !_wasAligned) HapticFeedback.mediumImpact();
    _wasAligned = aligned;

    final onTimes = _mode == Mode.times;
    final next = _next(times);
    final clock = s.timeParts(next.at, use24h: use24h);
    final countdown = s.countdown(next.at.difference(_now));
    final turn = diff.abs().toInt();

    final header = _Header(
      date: s.shortDate(_now),
      hijri: () {
        final h = HijriCalendar.fromDate(_now);
        return s.hijri(h.hDay, h.hMonth, h.hYear);
      }(),
      place: st.province?.name(thai: s.th),
      onSettings: () => showSettingsSheet(context, st),
    );

    final title = onTimes
        ? Semantics(
            label: '${s.next} ${s.prayerShort[next.prayer]}',
            value: '${s.time(next.at, use24h: use24h)}, $countdown',
            excludeSemantics: true,
            child: _Title(
              s.prayerShort[next.prayer],
              color: context.look.inkSoft,
              detail: clock.period == null ? countdown : '${clock.period}, $countdown',
            ),
          )
        : Semantics(
            label: s.qiblaCompass,
            child: _Title(
              !st.hasHeading
                  ? (st.hasCompass ? s.waitingCompass : s.noCompass(qibla.round()))
                  : aligned
                  ? s.facingQibla
                  : (diff > 0 ? s.turnRight(turn) : s.turnLeft(turn)),
            ),
          );

    final hero = AnimatedSwitcher(
      duration: still ? Duration.zero : const Duration(milliseconds: 300),
      layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: ExcludeSemantics(
        key: ValueKey(_mode),
        child: onTimes
            ? BigTime(clock: clock.clock, progress: next.progress)
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: _heading, end: _heading),
                duration: still ? Duration.zero : const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                builder: (context, heading, _) => CustomPaint(
                  // grey until it really points at the Qibla
                  painter: QiblaArrow(
                    angle: qibla - heading,
                    color: st.hasHeading ? context.look.accent : context.look.box,
                  ),
                ),
              ),
      ),
    );

    // Facing the Qibla turns the whole bottom to the accent, to see without reading.
    final lit = !onTimes && aligned;
    final ink = lit ? context.look.onAccent : context.look.inkSoft;
    // the same height in both modes, so switching never moves the buttons
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.15);
    final details = MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: SizedBox(
        height: 104 * math.max(1, scaler.scale(10) / 10),
        child: onTimes
            ? _TimesStrip(times: times, next: times.list[next.prayer] == next.at ? next.prayer : null)
            : _QiblaStrip(
                qibla: qibla,
                distance: PrayerCalc.distanceToKaaba(lat, lng).round(),
                calibrate: st.needsCalibration,
                ink: lit ? context.look.onAccent : context.look.ink,
                soft: ink,
              ),
      ),
    );
    final toggle = _toggle(lit: lit);
    Widget panel(Widget child) => AnimatedContainer(
      duration: still ? Duration.zero : const Duration(milliseconds: 350),
      color: lit ? context.look.accent : context.look.paper,
      child: child,
    );

    return LayoutBuilder(
      builder: (context, box) {
        final pad = MediaQuery.paddingOf(context);
        final gap = box.maxHeight < 700 ? 8.0 : 16.0;
        if (box.maxWidth > box.maxHeight && box.maxWidth >= 600) {
          return Row(
            children: [
              Expanded(
                child: SafeArea(
                  right: false,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        header,
                        const SizedBox(height: 12),
                        Expanded(child: hero),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 380 + pad.right,
                height: double.infinity,
                child: panel(
                  Padding(
                    padding: EdgeInsets.fromLTRB(12, pad.top, 12 + pad.right, pad.bottom),
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: DefaultTextStyle.merge(
                                style: lit ? TextStyle(color: context.look.onAccent) : null,
                                child: title,
                              ),
                            ),
                            const SizedBox(height: 20),
                            details,
                            const SizedBox(height: 16),
                            toggle,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }
        return Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Column(
                    children: [
                      header,
                      const SizedBox(height: 14),
                      title,
                      const SizedBox(height: 12),
                      Expanded(child: hero),
                    ],
                  ),
                ),
              ),
            ),
            panel(
              Padding(
                padding: EdgeInsets.fromLTRB(
                  12 + pad.left,
                  box.maxHeight < 700 ? 16 : 28,
                  12 + pad.right,
                  pad.bottom + 12 < 24 ? 24 : pad.bottom + 12,
                ),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        details,
                        SizedBox(height: gap),
                        toggle,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// What the big thing below is: the next prayer and how long until it, or which way to turn.
class _Title extends StatelessWidget {
  const _Title(this.text, {this.detail, this.color});
  final String text;
  final String? detail;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 50,
    child: Row(
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              text,
              style: TextStyle(
                fontSize: detail == null ? 30 : 34,
                fontWeight: FontWeight.w900,
                color: color,
                fontFeatures: kTabular,
              ),
            ),
          ),
        ),
        if (detail != null) ...[
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                detail!,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: color, fontFeatures: kTabular),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.date, required this.hijri, required this.onSettings, this.place});
  final String date, hijri;

  /// The province the times are for, when in Thailand.
  final String? place;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(date, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Row(
              children: [
                Flexible(
                  child: Text(
                    hijri,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: context.look.inkSoft),
                  ),
                ),
                if (place != null) ...[
                  const SizedBox(width: 10),
                  Icon(CupertinoIcons.location_solid, size: 12, color: context.look.inkSoft),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      place!,
                      semanticsLabel: S.of(context).timesFor(place!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: context.look.inkSoft),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
      Semantics(
        button: true,
        label: S.of(context).settings,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSettings,
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.centerRight,
            child: Icon(CupertinoIcons.slider_horizontal_3, size: 22, color: context.look.ink),
          ),
        ),
      ),
    ],
  );
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({super.key, required this.mode, required this.lit, required this.onChanged});
  final Mode mode;

  /// On the accent instead of white: facing the Qibla.
  final bool lit;
  final ValueChanged<Mode> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    Color ink(Mode m) => mode == m
        ? (lit ? context.look.accent : context.look.onAccent)
        : (lit ? context.look.onAccent : context.look.inkSoft);
    Widget item(Mode m, IconData icon, String label) => Expanded(
      child: Semantics(
        button: true,
        selected: mode == m,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(m),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Icon(icon, size: 16, color: ink(m)),
                    const SizedBox(width: 6),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      style: TextStyle(fontFamily: kFont, fontSize: 15, fontWeight: FontWeight.w700, color: ink(m)),
                      child: Text(label),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      width: 352,
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: lit ? context.look.accentDeep : context.look.box,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: Alignment(mode.index - 1.0, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / 3,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: lit ? context.look.onAccent : context.look.accent,
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                item(Mode.times, CupertinoIcons.clock, s.times),
                item(Mode.qibla, CupertinoIcons.location_north_fill, s.qibla),
                item(Mode.quran, CupertinoIcons.book, s.quran),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimesStrip extends StatelessWidget {
  const _TimesStrip({required this.times, required this.next});
  final PrayerTimes times;

  /// The next prayer's place in the list; null when it is tomorrow's.
  final int? next;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    final list = times.list;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 6; i++)
          Expanded(
            child: Builder(
              builder: (context) {
                final isNext = i == next;
                final color = isNext ? context.look.ink : context.look.inkSoft;
                return Semantics(
                  label: s.prayerNames[i],
                  value: s.time(list[i], use24h: use24h),
                  excludeSemantics: true,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isNext ? context.look.box : null,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            s.prayerShort[i],
                            style: TextStyle(
                              fontSize: 13,
                              color: color,
                              fontWeight: isNext ? FontWeight.w700 : FontWeight.w400,
                            ),
                          ),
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
                                      fontWeight: FontWeight.w700,
                                      color: color,
                                      fontFeatures: kTabular,
                                    ),
                                  ),
                                ),
                                // AM/PM on its own small line, so six times fit across a phone
                                if (t.period != null) Text(t.period!, style: TextStyle(fontSize: 11, color: color)),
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
    required this.qibla,
    required this.distance,
    required this.calibrate,
    required this.ink,
    required this.soft,
  });
  final double qibla;
  final int distance;
  final bool calibrate;
  final Color ink, soft;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    Widget stat(String title, String value, CrossAxisAlignment side) => Column(
      crossAxisAlignment: side,
      children: [
        Text(title, style: TextStyle(fontSize: 15, color: soft)),
        Text(
          value,
          style: TextStyle(fontSize: 26, height: 1.3, fontWeight: FontWeight.w900, color: ink),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              stat(s.qibla, '${qibla.round()}°', CrossAxisAlignment.start),
              stat(s.distance, s.km(distance), CrossAxisAlignment.end),
            ],
          ),
          if (calibrate)
            Expanded(
              child: Row(
                children: [
                  Icon(CupertinoIcons.exclamationmark_triangle_fill, size: 14, color: ink),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      s.calibrate,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, height: 1.2, color: ink),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
