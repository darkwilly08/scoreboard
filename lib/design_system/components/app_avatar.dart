import 'package:anotador/design_system/tokens.dart';
import 'package:flutter/material.dart';

/// Deterministic monogram avatar that stays harmonious with the M3 ColorScheme.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.initial,
    this.seedText,
    this.size = 44,
    this.isHighlighted = false,
  });

  final String initial;
  final String? seedText;
  final double size;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final Color bg;
    final Color fg;

    if (isHighlighted) {
      bg = scheme.primaryContainer;
      fg = scheme.onPrimaryContainer;
    } else {
      final hash = (seedText ?? initial).codeUnits.fold<int>(0, (a, b) => a + b);
      switch (hash % 3) {
        case 0:
          bg = scheme.secondaryContainer;
          fg = scheme.onSecondaryContainer;
          break;
        case 1:
          bg = scheme.tertiaryContainer;
          fg = scheme.onTertiaryContainer;
          break;
        default:
          bg = scheme.surfaceContainerHighest;
          fg = scheme.onSurface;
      }
    }

    final displayInitial =
        initial.trim().isNotEmpty ? initial.trim()[0].toUpperCase() : '?';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: isHighlighted
            ? Border.all(
                color: scheme.primary.withValues(alpha: 0.45),
                width: 1.5,
              )
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        displayInitial,
        style: (size >= 40 ? textTheme.titleMedium : textTheme.labelLarge)
            ?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Subtle staggered reveal for the first visible items in lists and feeds.
/// Respects OS reduced-motion settings automatically.
class AppStaggerItem extends StatefulWidget {
  const AppStaggerItem({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<AppStaggerItem> createState() => _AppStaggerItemState();
}

class _AppStaggerItemState extends State<AppStaggerItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.decelerate,
    );
    _offset = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: AppMotion.decelerate,
    ));

    if (widget.index < 8) {
      Future<void>.delayed(Duration(milliseconds: widget.index * 35), () {
        if (mounted) _controller.forward();
      });
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }

    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _offset,
        child: widget.child,
      ),
    );
  }
}
