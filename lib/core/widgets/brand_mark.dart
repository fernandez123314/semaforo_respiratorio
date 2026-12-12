import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({
    this.size = 42,
    this.semanticLabel,
    super.key,
  });

  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final Widget mark = SizedBox.square(
      dimension: size,
      child: const CustomPaint(painter: _BrandMarkPainter()),
    );

    if (semanticLabel == null) {
      return ExcludeSemantics(child: mark);
    }

    return Semantics(image: true, label: semanticLabel, child: mark);
  }
}

class BrandLockup extends StatelessWidget {
  const BrandLockup({
    required this.title,
    this.subtitle,
    this.markSize = 42,
    super.key,
  });

  final String title;
  final String? subtitle;
  final double markSize;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return MergeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          BrandMark(size: markSize),
          const SizedBox(width: 11),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      letterSpacing: 0.2,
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

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    if (w <= 0 || h <= 0) {
      return;
    }

    final Rect rect = Offset.zero & size;
    final RRect background = RRect.fromRectAndRadius(
      rect,
      Radius.circular(w * 0.285),
    );

    final Paint gradientPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[AppColors.teal600, AppColors.teal900],
      ).createShader(rect);
    canvas.drawRRect(background, gradientPaint);

    canvas.drawCircle(
      Offset(w * 0.27, h * 0.2),
      w * 0.23,
      Paint()..color = Colors.white.withValues(alpha: 0.07),
    );

    final Path shield = Path()
      ..moveTo(w * 0.5, h * 0.16)
      ..cubicTo(
        w * 0.67,
        h * 0.2,
        w * 0.79,
        h * 0.32,
        w * 0.79,
        h * 0.47,
      )
      ..cubicTo(
        w * 0.79,
        h * 0.67,
        w * 0.62,
        h * 0.8,
        w * 0.5,
        h * 0.86,
      )
      ..cubicTo(
        w * 0.38,
        h * 0.8,
        w * 0.21,
        h * 0.67,
        w * 0.21,
        h * 0.47,
      )
      ..cubicTo(
        w * 0.21,
        h * 0.32,
        w * 0.33,
        h * 0.2,
        w * 0.5,
        h * 0.16,
      )
      ..close();

    canvas.drawPath(
      shield,
      Paint()..color = Colors.white.withValues(alpha: 0.09),
    );
    canvas.drawPath(
      shield,
      Paint()
        ..color = AppColors.sand50.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022,
    );

    canvas.save();
    canvas.clipPath(shield);
    for (int index = 0; index < 3; index++) {
      final double y = h * (0.38 + (index * 0.12));
      final Path breath = Path()
        ..moveTo(w * 0.31, y)
        ..cubicTo(
          w * 0.39,
          y - (h * 0.055),
          w * 0.46,
          y + (h * 0.055),
          w * 0.54,
          y,
        )
        ..cubicTo(
          w * 0.62,
          y - (h * 0.045),
          w * 0.67,
          y + (h * 0.04),
          w * 0.71,
          y,
        );
      canvas.drawPath(
        breath,
        Paint()
          ..color = AppColors.sand50.withValues(alpha: 0.88 - (index * 0.16))
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.034
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) => false;
}
