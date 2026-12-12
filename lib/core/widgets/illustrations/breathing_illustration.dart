import 'package:flutter/material.dart';

/// Abstract breathing waves for the onboarding welcome page.
class BreathingIllustration extends StatelessWidget {
  const BreathingIllustration({
    required this.semanticLabel,
    this.aspectRatio = 1.32,
    super.key,
  });

  final String semanticLabel;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Semantics(
      image: true,
      label: semanticLabel,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: CustomPaint(
          painter: _BreathingPainter(
            primary: scheme.primary,
            secondary: scheme.secondary,
            tertiary: scheme.tertiary,
            soft: scheme.primaryContainer,
            outline: scheme.outlineVariant,
          ),
        ),
      ),
    );
  }
}

class _BreathingPainter extends CustomPainter {
  const _BreathingPainter({
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.soft,
    required this.outline,
  });

  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color soft;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Path backdrop = Path()
      ..moveTo(w * 0.12, h * 0.4)
      ..cubicTo(w * 0.08, h * 0.14, w * 0.4, h * 0.02, w * 0.65, h * 0.13)
      ..cubicTo(w * 0.92, h * 0.25, w * 0.96, h * 0.58, w * 0.79, h * 0.78)
      ..cubicTo(w * 0.61, h * 0.98, w * 0.22, h * 0.93, w * 0.1, h * 0.72)
      ..close();
    canvas.drawPath(backdrop, Paint()..color = soft.withValues(alpha: 0.72));

    canvas.drawCircle(
      Offset(w * 0.52, h * 0.52),
      w * 0.27,
      Paint()
        ..color = outline.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final List<(Color, double, double)> waves = <(Color, double, double)>[
      (primary, 0.42, 6.2),
      (secondary, 0.56, 5.0),
      (tertiary, 0.7, 4.0),
    ];

    for (final (Color color, double yFactor, double width) in waves) {
      final double y = h * yFactor;
      final Path path = Path()
        ..moveTo(w * 0.17, y)
        ..cubicTo(
          w * 0.3,
          y - (h * 0.1),
          w * 0.4,
          y + (h * 0.1),
          w * 0.52,
          y,
        )
        ..cubicTo(
          w * 0.64,
          y - (h * 0.09),
          w * 0.74,
          y + (h * 0.07),
          w * 0.84,
          y,
        );

      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        Offset(w * 0.84, y),
        width * 0.7,
        Paint()..color = color.withValues(alpha: 0.24),
      );
    }

    final List<Offset> dots = <Offset>[
      Offset(w * 0.2, h * 0.25),
      Offset(w * 0.3, h * 0.83),
      Offset(w * 0.76, h * 0.24),
      Offset(w * 0.88, h * 0.58),
      Offset(w * 0.68, h * 0.88),
    ];
    for (int index = 0; index < dots.length; index++) {
      canvas.drawCircle(
        dots[index],
        index.isEven ? 3.4 : 2.2,
        Paint()
          ..color = (index.isEven ? primary : secondary).withValues(alpha: 0.3),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BreathingPainter oldDelegate) {
    return primary != oldDelegate.primary ||
        secondary != oldDelegate.secondary ||
        tertiary != oldDelegate.tertiary ||
        soft != oldDelegate.soft ||
        outline != oldDelegate.outline;
  }
}
