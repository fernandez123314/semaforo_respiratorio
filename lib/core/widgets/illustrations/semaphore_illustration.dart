import 'package:flutter/material.dart';

import '../../theme/app_status_colors.dart';

/// A calm, non-alarming visual representation of the three educational levels.
class SemaphoreIllustration extends StatelessWidget {
  const SemaphoreIllustration({
    required this.semanticLabel,
    this.aspectRatio = 1.05,
    this.showBackdrop = true,
    super.key,
  });

  final String semanticLabel;
  final double aspectRatio;
  final bool showBackdrop;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppStatusColors status = context.statusColors;

    return Semantics(
      image: true,
      label: semanticLabel,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: CustomPaint(
          painter: _SemaphorePainter(
            surface: scheme.surfaceContainerLowest,
            outline: scheme.outlineVariant,
            primary: scheme.primary,
            success: status.success,
            warning: status.warning,
            danger: status.danger,
            showBackdrop: showBackdrop,
          ),
        ),
      ),
    );
  }
}

class _SemaphorePainter extends CustomPainter {
  const _SemaphorePainter({
    required this.surface,
    required this.outline,
    required this.primary,
    required this.success,
    required this.warning,
    required this.danger,
    required this.showBackdrop,
  });

  final Color surface;
  final Color outline;
  final Color primary;
  final Color success;
  final Color warning;
  final Color danger;
  final bool showBackdrop;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    if (showBackdrop) {
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.5),
        w * 0.4,
        Paint()..color = primary.withValues(alpha: 0.07),
      );
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.5),
        w * 0.31,
        Paint()
          ..color = outline.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    canvas.save();
    canvas.translate(w * 0.5, h * 0.5);
    canvas.rotate(-0.08);
    canvas.translate(-w * 0.5, -h * 0.5);

    final Path breath = Path()
      ..moveTo(w * 0.03, h * 0.34)
      ..cubicTo(
        w * 0.25,
        h * 0.24,
        w * 0.36,
        h * 0.64,
        w * 0.58,
        h * 0.6,
      )
      ..cubicTo(
        w * 0.76,
        h * 0.56,
        w * 0.83,
        h * 0.36,
        w * 0.98,
        h * 0.3,
      );
    canvas.drawPath(
      breath,
      Paint()
        ..color = primary.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    final Rect body = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.52),
      width: w * 0.3,
      height: h * 0.7,
    );
    final RRect capsule = RRect.fromRectAndRadius(
      body,
      Radius.circular(w * 0.15),
    );

    canvas.drawShadow(
      Path()..addRRect(capsule),
      const Color(0x33000000),
      12,
      false,
    );
    canvas.drawRRect(capsule, Paint()..color = surface);
    canvas.drawRRect(
      capsule,
      Paint()
        ..color = outline.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final List<(Color, double)> lights = <(Color, double)>[
      (success, 0.33),
      (warning, 0.52),
      (danger, 0.71),
    ];

    for (final (Color color, double yFactor) in lights) {
      final Offset center = Offset(w * 0.5, h * yFactor);
      canvas.drawCircle(
        center,
        w * 0.072,
        Paint()..color = color.withValues(alpha: 0.14),
      );
      canvas.drawCircle(center, w * 0.052, Paint()..color = color);
      canvas.drawCircle(
        center.translate(-w * 0.014, -h * 0.012),
        w * 0.014,
        Paint()..color = Colors.white.withValues(alpha: 0.28),
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SemaphorePainter oldDelegate) {
    return surface != oldDelegate.surface ||
        outline != oldDelegate.outline ||
        primary != oldDelegate.primary ||
        success != oldDelegate.success ||
        warning != oldDelegate.warning ||
        danger != oldDelegate.danger ||
        showBackdrop != oldDelegate.showBackdrop;
  }
}
