// lib/weather_icon.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A cute, colourful weather-condition icon drawn with code,
/// so no image files are needed. The icon changes with the real
/// condition and with day/night:
/// clear sun/moon, clouds with sun/moon, rain, drizzle,
/// thunderstorm, snow and fog/haze.
class WeatherIcon extends StatelessWidget {
  final String condition;
  final bool isDay;
  final double size;

  const WeatherIcon({
    super.key,
    required this.condition,
    required this.isDay,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _WeatherIconPainter(
          condition: condition.toLowerCase(),
          isDay: isDay,
        ),
      ),
    );
  }
}

class _WeatherIconPainter extends CustomPainter {
  final String condition;
  final bool isDay;

  _WeatherIconPainter({required this.condition, required this.isDay});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;

    switch (condition) {
      case 'clear':
        if (isDay) {
          _sun(canvas, Offset(s * 0.5, s * 0.5), s * 0.26, s);
        } else {
          _moon(canvas, Offset(s * 0.46, s * 0.5), s * 0.32);
          _star(canvas, Offset(s * 0.78, s * 0.26), s * 0.09);
          _star(canvas, Offset(s * 0.68, s * 0.62), s * 0.06);
        }
        break;
      case 'thunderstorm':
        _cloud(canvas, s, top: 0.10, dark: true);
        _bolt(canvas, s);
        break;
      case 'rain':
        _cloud(canvas, s, top: 0.08);
        _rainDrops(canvas, s, count: 3);
        break;
      case 'drizzle':
        _cloud(canvas, s, top: 0.08);
        _rainDrops(canvas, s, count: 2);
        break;
      case 'snow':
        _cloud(canvas, s, top: 0.08);
        _snowflakes(canvas, s);
        break;
      case 'mist':
      case 'fog':
      case 'haze':
      case 'smoke':
      case 'dust':
        _cloud(canvas, s, top: 0.04);
        _fogLines(canvas, s);
        break;
      default: // Clouds and anything else: sun/moon behind a cloud.
        if (isDay) {
          _sun(canvas, Offset(s * 0.34, s * 0.34), s * 0.20, s);
        } else {
          _moon(canvas, Offset(s * 0.34, s * 0.32), s * 0.22);
          _star(canvas, Offset(s * 0.72, s * 0.18), s * 0.07);
        }
        _cloud(canvas, s, top: 0.30);
        break;
    }
  }

  void _sun(Canvas canvas, Offset center, double radius, double s) {
    // Rays
    final rayPaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = s * 0.055
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final inner = radius * 1.35;
      final outer = radius * 1.75;
      canvas.drawLine(
        center + Offset(math.cos(angle) * inner, math.sin(angle) * inner),
        center + Offset(math.cos(angle) * outer, math.sin(angle) * outer),
        rayPaint,
      );
    }
    // Body with a warm gradient
    final rect = Rect.fromCircle(center: center, radius: radius);
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFE082), Color(0xFFFF8F00)],
      ).createShader(rect);
    canvas.drawCircle(center, radius, bodyPaint);
    // Soft highlight
    canvas.drawCircle(
      center + Offset(-radius * 0.35, -radius * 0.35),
      radius * 0.38,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  void _moon(Canvas canvas, Offset center, double radius) {
    final big = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    final cut = Path()
      ..addOval(
        Rect.fromCircle(
          center: center + Offset(radius * 0.55, -radius * 0.35),
          radius: radius * 0.85,
        ),
      );
    final crescent = Path.combine(PathOperation.difference, big, cut);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFB39DDB), Color(0xFF5E35B1)],
      ).createShader(rect);
    canvas.drawPath(crescent, paint);
  }

  void _star(Canvas canvas, Offset center, double r) {
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 - math.pi / 2;
      final radius = i.isEven ? r : r * 0.38;
      final point =
          center + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFD54F));
  }

  /// Puffy cloud made of circles and a rounded base, white on top
  /// fading to soft blue-grey at the bottom.
  void _cloud(Canvas canvas, double s, {required double top, bool dark = false}) {
    final cloudRect = Rect.fromLTWH(s * 0.08, s * top, s * 0.84, s * 0.55);
    final colors = dark
        ? const [Color(0xFF90A4AE), Color(0xFF455A64)]
        : const [Colors.white, Color(0xFFB0C4DE)];
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
      ).createShader(cloudRect);

    // Soft shadow under the cloud
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.18)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.03);
    canvas.drawOval(
      Rect.fromLTWH(s * 0.16, s * (top + 0.50), s * 0.68, s * 0.10),
      shadowPaint,
    );

    canvas.drawCircle(Offset(s * 0.36, s * (top + 0.34)), s * 0.20, paint);
    canvas.drawCircle(Offset(s * 0.58, s * (top + 0.26)), s * 0.26, paint);
    canvas.drawCircle(Offset(s * 0.76, s * (top + 0.38)), s * 0.17, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.16, s * (top + 0.34), s * 0.68, s * 0.22),
        Radius.circular(s * 0.11),
      ),
      paint,
    );
  }

  void _rainDrops(Canvas canvas, double s, {required int count}) {
    final paint = Paint()
      ..color = const Color(0xFF42A5F5)
      ..strokeWidth = s * 0.07
      ..strokeCap = StrokeCap.round;
    final positions = count == 3 ? [0.32, 0.52, 0.72] : [0.40, 0.62];
    for (final x in positions) {
      canvas.drawLine(
        Offset(s * x, s * 0.72),
        Offset(s * (x - 0.05), s * 0.90),
        paint,
      );
    }
  }

  void _bolt(Canvas canvas, double s) {
    final path = Path()
      ..moveTo(s * 0.56, s * 0.60)
      ..lineTo(s * 0.40, s * 0.86)
      ..lineTo(s * 0.52, s * 0.86)
      ..lineTo(s * 0.44, s * 1.0)
      ..lineTo(s * 0.68, s * 0.74)
      ..lineTo(s * 0.55, s * 0.74)
      ..close();
    final rect = Rect.fromLTWH(s * 0.40, s * 0.60, s * 0.28, s * 0.40);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFEE58), Color(0xFFFF8F00)],
      ).createShader(rect);
    canvas.drawPath(path, paint);
  }

  void _snowflakes(Canvas canvas, double s) {
    final paint = Paint()
      ..color = const Color(0xFFB3E5FC)
      ..strokeWidth = s * 0.045
      ..strokeCap = StrokeCap.round;
    for (final x in [0.32, 0.52, 0.72]) {
      final center = Offset(s * x, s * 0.82);
      final r = s * 0.09;
      for (int i = 0; i < 3; i++) {
        final angle = i * math.pi / 3;
        canvas.drawLine(
          center + Offset(math.cos(angle) * r, math.sin(angle) * r),
          center - Offset(math.cos(angle) * r, math.sin(angle) * r),
          paint,
        );
      }
    }
  }

  void _fogLines(Canvas canvas, double s) {
    final paint = Paint()
      ..color = const Color(0xFFCFD8DC)
      ..strokeWidth = s * 0.065
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(s * 0.24, s * 0.72), Offset(s * 0.76, s * 0.72), paint);
    canvas.drawLine(Offset(s * 0.32, s * 0.84), Offset(s * 0.84, s * 0.84), paint);
    canvas.drawLine(Offset(s * 0.20, s * 0.96), Offset(s * 0.64, s * 0.96), paint);
  }

  @override
  bool shouldRepaint(_WeatherIconPainter oldDelegate) {
    return oldDelegate.condition != condition || oldDelegate.isDay != isDay;
  }
}
