import 'package:flutter/material.dart';

/// Two abstract figures protected by an arch.
class FamilyProtectionIllustration extends StatelessWidget {
  const FamilyProtectionIllustration({
    required this.semanticLabel,
    this.aspectRatio = 1.25,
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
          painter: _FamilyProtectionPainter(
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

class _FamilyProtectionPainter extends CustomPainter {
  const _FamilyProtectionPainter({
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
      ..moveTo(w * 0.14, h * 0.58)
      ..cubicTo(w * 0.1, h * 0.26, w * 0.42, h * 0.06, w * 0.68, h * 0.16)
      ..cubicTo(w * 0.92, h * 0.26, w * 0.97, h * 0.62, w * 0.82, h * 0.82)
      ..cubicTo(w * 0.64, h * 1.02, w * 0.22, h * 0.98, w * 0.1, h * 0.76)
      ..close();
    canvas.drawPath(backdrop, Paint()..color = soft.withValues(alpha: 0.7));

    final Path arch = Path()
      ..moveTo(w * 0.23, h * 0.78)
      ..cubicTo(
        w * 0.23,
        h * 0.34,
        w * 0.37,
        h * 0.16,
        w * 0.5,
        h * 0.16,
      )
      ..cubicTo(
        w * 0.63,
        h * 0.16,
        w * 0.77,
        h * 0.34,
        w * 0.77,
        h * 0.78,
      );
    canvas.drawPath(
      arch,
      Paint()
        ..color = primary.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      arch,
      Paint()
        ..color = primary.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    final Offset guardianHead = Offset(w * 0.43, h * 0.45);
    final Offset childHead = Offset(w * 0.59, h * 0.58);

    canvas.drawCircle(
      guardianHead,
      w * 0.055,
      Paint()..color = primary,
    );
    final RRect guardianBody = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.43, h * 0.66),
        width: w * 0.17,
        height: h * 0.25,
      ),
      Radius.circular(w * 0.085),
    );
    canvas.drawRRect(guardianBody, Paint()..color = primary);

    canvas.drawCircle(childHead, w * 0.043, Paint()..color = secondary);
    final RRect childBody = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.59, h * 0.72),
        width: w * 0.12,
        height: h * 0.17,
      ),
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(childBody, Paint()..color = secondary);

    canvas.drawLine(
      Offset(w * 0.29, h * 0.82),
      Offset(w * 0.7, h * 0.82),
      Paint()
        ..color = outline.withValues(alpha: 0.8)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(
      Offset(w * 0.29, h * 0.3),
      w * 0.018,
      Paint()..color = surface.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      Offset(w * 0.72, h * 0.27),
      w * 0.012,
      Paint()..color = secondary.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(covariant _FamilyProtectionPainter oldDelegate) {
    return primary != oldDelegate.primary ||
        secondary != oldDelegate.secondary ||
        soft != oldDelegate.soft ||
        surface != oldDelegate.surface ||
        outline != oldDelegate.outline;
  }
}
