import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';

/// The four-point star from the SkoolzStar mark: active-tab marker, praise,
/// decorative accents. `brand.onPrimaryAccent` unless [color] is given.
class BrandStar extends StatelessWidget {
  const BrandStar({this.size = 12, this.color, super.key});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _StarPainter(color ?? context.brand.onPrimaryAccent),
  );
}

/// The shield crest. [filled] draws it on a navy shield (avatars, the
/// institute pill); otherwise it is a gold outline (sign-in, splash).
class BrandCrest extends StatelessWidget {
  const BrandCrest({this.size = 76, this.filled = false, super.key});

  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return CustomPaint(
      size: Size.square(size),
      painter: _CrestPainter(
        gold: brand.onPrimaryAccent,
        shield: filled ? brand.primary : null,
      ),
    );
  }
}

// Paths follow the design's 24 / 100 unit SVG artboards, scaled to the size.

class _StarPainter extends CustomPainter {
  const _StarPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 24;
    canvas.drawPath(
      _star(k, cx: 12, cy: 12, r: 11, pinch: 1.2),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}

class _CrestPainter extends CustomPainter {
  const _CrestPainter({required this.gold, this.shield});

  static const double _innerShieldMinSize = 40;

  final Color gold;
  final Color? shield;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 100;
    final outline = Path()
      ..moveTo(50 * k, 4 * k)
      ..quadraticBezierTo(68 * k, 12.5 * k, 86 * k, 13.5 * k)
      ..lineTo(86 * k, 46 * k)
      ..quadraticBezierTo(86 * k, 78 * k, 50 * k, 96 * k)
      ..quadraticBezierTo(14 * k, 78 * k, 14 * k, 46 * k)
      ..lineTo(14 * k, 13.5 * k)
      ..quadraticBezierTo(32 * k, 12.5 * k, 50 * k, 4 * k)
      ..close();
    final stroke = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (shield != null) {
      canvas.drawPath(outline, Paint()..color = shield!);
    } else {
      canvas.drawPath(outline, stroke);
    }
    // Hairline inner shield; at avatar sizes it would only blur the mark.
    if (size.width >= _innerShieldMinSize) {
      canvas.drawPath(
        Path()
          ..moveTo(50 * k, 10.5 * k)
          ..quadraticBezierTo(65 * k, 18 * k, 80 * k, 19 * k)
          ..lineTo(80 * k, 46 * k)
          ..quadraticBezierTo(80 * k, 72 * k, 50 * k, 88.5 * k)
          ..quadraticBezierTo(20 * k, 72 * k, 20 * k, 46 * k)
          ..lineTo(20 * k, 19 * k)
          ..quadraticBezierTo(35 * k, 18 * k, 50 * k, 10.5 * k)
          ..close(),
        Paint()
          ..color = gold.withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9 * k,
      );
    }
    // Star: top 17, bottom 67, arms at 34 / 66, waist 42.
    canvas.drawPath(
      Path()
        ..moveTo(50 * k, 17 * k)
        ..quadraticBezierTo(52.1 * k, 39 * k, 66 * k, 42 * k)
        ..quadraticBezierTo(52.1 * k, 45 * k, 50 * k, 67 * k)
        ..quadraticBezierTo(47.9 * k, 45 * k, 34 * k, 42 * k)
        ..quadraticBezierTo(47.9 * k, 39 * k, 50 * k, 17 * k)
        ..close(),
      Paint()..color = gold,
    );
    // Open book.
    canvas.drawPath(
      Path()
        ..moveTo(31 * k, 74 * k)
        ..quadraticBezierTo(40.5 * k, 68.5 * k, 50 * k, 74 * k)
        ..quadraticBezierTo(59.5 * k, 68.5 * k, 69 * k, 74 * k),
      stroke..strokeWidth = 2.4 * k,
    );
  }

  @override
  bool shouldRepaint(_CrestPainter old) =>
      old.gold != gold || old.shield != shield;
}

/// Four curved arms meeting at ([cx], [cy]); [pinch] is how far the control
/// points sit from the centre (smaller = sharper star).
Path _star(
  double k, {
  required double cx,
  required double cy,
  required double r,
  required double pinch,
}) {
  final p = pinch * k;
  final x = cx * k;
  final y = cy * k;
  final rr = r * k;
  return Path()
    ..moveTo(x, y - rr)
    ..quadraticBezierTo(x + p, y - p, x + rr, y)
    ..quadraticBezierTo(x + p, y + p, x, y + rr)
    ..quadraticBezierTo(x - p, y + p, x - rr, y)
    ..quadraticBezierTo(x - p, y - p, x, y - rr)
    ..close();
}
