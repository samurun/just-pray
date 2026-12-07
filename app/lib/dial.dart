// The one dial of the app. In time mode it is a 24-hour clock with noon at the top and
// each prayer's span as a coloured arc; in Qibla mode the same ring becomes a compass.
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';

import 'prayer_calc.dart';
import 'sky.dart';

double _rad(double d) => d * math.pi / 180;

/// Point at [radius] from [c] at compass angle [deg] (0 = up, clockwise).
Offset _at(Offset c, double radius, double deg) =>
    c + Offset(math.sin(_rad(deg)) * radius, -math.cos(_rad(deg)) * radius);

void _text(Canvas canvas, String s, Offset center, TextStyle style, TextScaler scaler) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: style.fontFamily == null ? style.copyWith(fontFamily: kFont) : style,
    ),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

/// Ring radius shared by both dials, leaving room outside for prayer names and the Qibla arrow.
double dialRadius(Size size) => math.min(size.width, size.height) / 2 - 44;

/// Angle on the 24-hour dial: noon at the top, midnight at the bottom.
double clockAngle(DateTime t) {
  final l = t.toLocal();
  final h = l.hour + l.minute / 60 + l.second / 3600;
  return (h - 12) / 24 * 360;
}

class TimeDialPainter extends CustomPainter {
  TimeDialPainter({required this.times, required this.now, required this.labels, required this.scaler});

  final PrayerTimes times;
  final DateTime now;
  final List<String> labels;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = dialRadius(size);
    const stroke = 12.0;

    // faint full ring
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = kLine,
    );

    // each prayer's span, up to the next one (isha wraps past midnight to fajr)
    final t = times.list;
    const ends = {0: 1, 2: 3, 3: 4, 4: 5, 5: 0};
    for (final MapEntry(key: i, value: j) in ends.entries) {
      final a0 = clockAngle(t[i]);
      var a1 = clockAngle(t[j]);
      if (a1 <= a0) a1 += 360;
      final gap = 1.6;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        _rad(a0 - 90 + gap),
        _rad(a1 - a0 - 2 * gap),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = kPrayerColors[i],
      );
    }

    // hour ticks inside the ring
    for (var h = 0; h < 24; h++) {
      final a = (h - 12) / 24 * 360;
      final major = h % 6 == 0;
      canvas.drawLine(
        _at(c, r - stroke / 2 - 6, a),
        _at(c, r - stroke / 2 - (major ? 14 : 9), a),
        Paint()
          ..strokeWidth = major ? 2 : 1
          ..color = major ? kInkSoft : kInkFaint,
      );
      if (major) {
        _text(
          canvas,
          '$h',
          _at(c, r - stroke / 2 - 26, a),
          const TextStyle(fontSize: 11, color: kInkFaint, fontWeight: FontWeight.w400),
          scaler,
        );
      }
    }

    // prayer names just outside the ring at their start, pushed out by their own size so
    // long names beside the ring (3 and 9 o'clock) don't run into it
    for (final i in const [0, 2, 3, 4, 5]) {
      final a = clockAngle(t[i]);
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(fontFamily: kFont, fontSize: 11, color: kPrayerColors[i], fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final anchor = _at(c, r + stroke / 2 + 6, a);
      final center = anchor + Offset(math.sin(_rad(a)) * tp.width / 2, -math.cos(_rad(a)) * tp.height / 2);
      tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
    }

    // now: a bright dot riding the ring
    final p = _at(c, r, clockAngle(now));
    canvas.drawCircle(p, 11, Paint()..color = const Color(0x33FFFFFF));
    canvas.drawCircle(p, 7, Paint()..color = kInk);
  }

  @override
  bool shouldRepaint(TimeDialPainter old) => old.now.second != now.second || old.times != times || old.scaler != scaler;
}

/// The compass from the first version of the app (in the style of Apple's Compass), drawn in
/// white on the sky: the face turns with the phone, the line at the top marks where the phone
/// points, and the arrow on the rim marks the Qibla.
class QiblaDialPainter extends CustomPainter {
  QiblaDialPainter({
    required this.heading,
    required this.qibla,
    required this.aligned,
    required this.accent,
    required this.scaler,
  });

  final double heading, qibla;
  final bool aligned;
  final Color accent;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = dialRadius(size); // same ring as the time dial, so switching modes doesn't jump

    // ticks every 2°, long ones every 30°
    for (var i = 0; i < 180; i++) {
      final major = i % 15 == 0;
      final a = i * 2 - heading;
      canvas.drawLine(
        _at(c, r, a),
        _at(c, r - (major ? 14 : 8), a),
        Paint()
          ..strokeWidth = major ? 2 : 1
          ..color = major ? kInk : kInkFaint,
      );
    }
    for (var d = 0; d < 360; d += 30) {
      _text(
        canvas,
        '$d',
        _at(c, r - 28, d - heading),
        const TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: kInkSoft),
        scaler,
      );
    }
    const letters = ['N', 'E', 'S', 'W'];
    for (var i = 0; i < 4; i++) {
      _text(
        canvas,
        letters[i],
        _at(c, r - 56, i * 90 - heading),
        TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: i == 0 ? const Color(0xFFFF7A6B) : kInk),
        scaler,
      );
    }

    // Qibla arrow on the rim, pointing outwards
    final qa = qibla - heading;
    final arrowAt = _at(c, r + 18, qa);
    canvas.save();
    canvas.translate(arrowAt.dx, arrowAt.dy);
    canvas.rotate(_rad(qa));
    const icon = CupertinoIcons.location_north_fill;
    _text(
      canvas,
      String.fromCharCode(icon.codePoint),
      Offset.zero,
      TextStyle(
        fontSize: 22,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        color: aligned ? kAligned : accent,
      ),
      TextScaler.noScaling,
    );
    canvas.restore();

    // where the phone points (fixed at the top)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c + Offset(0, -r - 4), width: 3, height: 34),
        const Radius.circular(1.5),
      ),
      Paint()..color = aligned ? kAligned : kInk,
    );
  }

  @override
  bool shouldRepaint(QiblaDialPainter old) =>
      old.heading != heading ||
      old.qibla != qibla ||
      old.aligned != aligned ||
      old.accent != accent ||
      old.scaler != scaler;
}
