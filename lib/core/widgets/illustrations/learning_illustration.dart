import 'package:flutter/material.dart';

/// An abstract open book for the educational library.
class LearningIllustration extends StatelessWidget {
  const LearningIllustration({
    required this.semanticLabel,
    this.aspectRatio = 1.3,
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
          painter: _LearningPainter(
            primary: scheme.primary,
            secondary: scheme.secondary,
            soft: scheme.primaryContainer,
            surface: scheme.surfaceContainerLowest,
            outline: scheme.outlineVariant,
          ),
        ),
      ),
    );
  }
}

class _LearningPainter extends CustomPainter {
  const _LearningPainter({
    required this.primary,
    required this.secondary,
    required this.soft,
    required this.surface,
    required this.outline,
  });

  final Color primary;
  final Color secondary;
  final Color soft;
  final Color surface;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Path backdrop = Path()
      ..moveTo(w * 0.13, h * 0.44)
      ..cubicTo(w * 0.12, h * 0.18, w * 0.4, h * 0.05, w * 0.65, h * 0.14)
      ..cubicTo(w * 0.9, h * 0.24, w * 0.96, h * 0.57, w * 0.82, h * 0.78)
      ..cubicTo(w * 0.67, h * 0.99, w * 0.25, h * 0.96, w * 0.11, h * 0.74)
      ..close();
    canvas.drawPath(backdrop, Paint()..color = soft.withValues(alpha: 0.7));

    final Path leftPage = Path()
      ..moveTo(w * 0.5, h * 0.34)
      ..cubicTo(w * 0.4, h * 0.27, w * 0.27, h * 0.27, w * 0.19, h * 0.32)
      ..lineTo(w * 0.2, h * 0.75)
      ..cubicTo(w * 0.29, h * 0.7, w * 0.41, h * 0.71, w * 0.5, h * 0.78)
      ..close();
    final Path rightPage = Path()
      ..moveTo(w * 0.5, h * 0.34)
      ..cubicTo(w * 0.6, h * 0.27, w * 0.73, h * 0.27, w * 0.81, h * 0.32)
      ..lineTo(w * 0.8, h * 0.75)
      ..cubicTo(w * 0.71, h * 0.7, w * 0.59, h * 0.71, w * 0.5, h * 0.78)
      ..close();

    canvas.drawPath(leftPage, Paint()..color = surface);
    canvas.drawPath(rightPage, Paint()..color = surface);
    canvas.drawPath(
      leftPage,
      Paint()
        ..color = outline.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawPath(
      rightPage,
      Paint()
        ..color = outline.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    canvas.drawLine(
      Offset(w * 0.5, h * 0.35),
      Offset(w * 0.5, h * 0.77),
      Paint()
        ..color = primary.withValues(alpha: 0.4)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    for (int index = 0; index < 3; index++) {
      final double y = h * (0.44 + (index * 0.1));
      canvas.drawLine(
        Offset(w * 0.27, y),
        Offset(w * 0.43, y + (h * 0.01)),
        Paint()
          ..color = primary.withValues(alpha: 0.3)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        Offset(w * 0.57, y + (h * 0.01)),
        Offset(w * 0.73, y),
        Paint()
          ..color = secondary.withValues(alpha: 0.3)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }

    final Path sparkle = Path()
      ..moveTo(w * 0.78, h * 0.17)
      ..lineTo(w * 0.795, h * 0.22)
      ..lineTo(w * 0.84, h * 0.235)
      ..lineTo(w * 0.795, h * 0.25)
      ..lineTo(w * 0.78, h * 0.3)
      ..lineTo(w * 0.765, h * 0.25)
      ..lineTo(w * 0.72, h * 0.235)
      ..lineTo(w * 0.765, h * 0.22)
      ..close();
    canvas.drawPath(sparkle, Paint()..color = secondary.withValues(alpha: 0.5));

    canvas.drawCircle(
      Offset(w * 0.23, h * 0.2),
      w * 0.014,
      Paint()..color = primary.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant _LearningPainter oldDelegate) {
    return primary != oldDelegate.primary ||
        secondary != oldDelegate.secondary ||
        soft != oldDelegate.soft ||
        surface != oldDelegate.surface ||
        outline != oldDelegate.outline;
  }
}
