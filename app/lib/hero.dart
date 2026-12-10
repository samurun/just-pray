// The one big thing on the screen: the next prayer's time, or the arrow to the Qibla.
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';

import 'look.dart';

/// The time in huge digits, hour over minute, which fill with the accent from the bottom up
/// as it gets near ([progress] 0 to 1).
class BigTime extends StatelessWidget {
  const BigTime({super.key, required this.clock, required this.progress});
  final String clock;
  final double progress;

  static const _line = 0.885; // line height, in ems
  // where the digits' ink starts and ends in the two lines, in ems
  static const _top = 0.07, _bottom = 1.69;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = math.min(320.0, math.min(box.maxHeight / (2 * _line), box.maxWidth / 1.7));
      final edge = (_bottom - (_bottom - _top) * progress.clamp(0.0, 1.0)) / (2 * _line);
      return Center(
        child: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [context.look.box, context.look.box, context.look.accent, context.look.accent],
            stops: [0, edge, edge, 1],
          ).createShader(rect),
          child: Text(
            clock.replaceFirst(':', '\n'),
            textAlign: TextAlign.center,
            textScaler: TextScaler.noScaling, // as big as fits already
            style: TextStyle(
              fontFamily: kFont,
              color: context.look.accent,
              fontSize: size,
              fontWeight: FontWeight.w900,
              height: _line,
              leadingDistribution: TextLeadingDistribution.even,
              letterSpacing: size * -0.038,
            ),
          ),
        ),
      );
    },
  );
}

/// An arrow to the Qibla, [angle] degrees clockwise from where the phone points.
class QiblaArrow extends CustomPainter {
  const QiblaArrow({required this.angle, required this.color});
  final double angle;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(angle * math.pi / 180);
    canvas.scale(math.min(400, size.shortestSide) / 390);
    final path = Path()
      ..addPolygon(const [
        Offset(0, -160),
        Offset(110, 0),
        Offset(43, 0),
        Offset(43, 155),
        Offset(-43, 155),
        Offset(-43, 0),
        Offset(-110, 0),
      ], true);
    final paint = Paint()..color = color;
    canvas.drawPath(path, paint);
    // the same shape's outline rounds its corners
    canvas.drawPath(
      path,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(QiblaArrow old) => old.angle != angle || old.color != color;
}
