import 'package:flutter/material.dart';

/// Compact crisp vector die face (1–6 pips) for the fixed Generala icon rail.
class GeneralaDiceIcon extends StatelessWidget {
  const GeneralaDiceIcon({
    super.key,
    required this.value,
    this.size = 28,
    this.isEmphasized = false,
  }) : assert(value >= 1 && value <= 6);

  final int value;
  final double size;
  final bool isEmphasized;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bgColor = isEmphasized
        ? scheme.primaryContainer
        : scheme.surfaceContainerHighest.withValues(alpha: 0.72);
    final borderColor = isEmphasized
        ? scheme.primary.withValues(alpha: 0.45)
        : scheme.outlineVariant.withValues(alpha: 0.7);
    final pipColor =
        isEmphasized ? scheme.onPrimaryContainer : scheme.onSurface;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DiceFacePainter(
          value: value,
          backgroundColor: bgColor,
          borderColor: borderColor,
          pipColor: pipColor,
        ),
      ),
    );
  }
}

/// Matching rounded-square single-letter monogram badge for major Generala
/// categories (`E`, `F`, `P`, `G`, `D` / `S`, `F`, `P`, `G`, `D`).
class GeneralaMajorBadge extends StatelessWidget {
  const GeneralaMajorBadge({
    super.key,
    required this.letter,
    this.size = 28,
  });

  final String letter;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(size * 0.24),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.6),
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Text(
            letter.toUpperCase(),
            maxLines: 1,
            style: textTheme.labelLarge?.copyWith(
              color: scheme.onSecondaryContainer,
              fontWeight: FontWeight.w700,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _DiceFacePainter extends CustomPainter {
  const _DiceFacePainter({
    required this.value,
    required this.backgroundColor,
    required this.borderColor,
    required this.pipColor,
  });

  final int value;
  final Color backgroundColor;
  final Color borderColor;
  final Color pipColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.6),
      Radius.circular(size.width * 0.24),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = backgroundColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = borderColor
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke,
    );

    final pipPaint = Paint()
      ..color = pipColor
      ..style = PaintingStyle.fill;

    final r = size.width * 0.092;
    final lo = size.width * 0.28;
    final mid = size.width * 0.50;
    final hi = size.width * 0.72;

    final pips = switch (value) {
      1 => [Offset(mid, mid)],
      2 => [Offset(lo, lo), Offset(hi, hi)],
      3 => [Offset(lo, lo), Offset(mid, mid), Offset(hi, hi)],
      4 => [
          Offset(lo, lo),
          Offset(hi, lo),
          Offset(lo, hi),
          Offset(hi, hi),
        ],
      5 => [
          Offset(lo, lo),
          Offset(hi, lo),
          Offset(mid, mid),
          Offset(lo, hi),
          Offset(hi, hi),
        ],
      _ => [
          Offset(lo, lo),
          Offset(hi, lo),
          Offset(lo, mid),
          Offset(hi, mid),
          Offset(lo, hi),
          Offset(hi, hi),
        ],
    };

    for (final offset in pips) {
      canvas.drawCircle(offset, r, pipPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DiceFacePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.pipColor != pipColor;
  }
}
