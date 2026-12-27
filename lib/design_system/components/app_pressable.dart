import 'package:anotador/design_system/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Tactile pressable surface with subtle scale-down micro-interaction (0.975)
/// and ripple feedback. Respects reduced-motion settings automatically.
class AppPressable extends StatefulWidget {
  const AppPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius,
    this.color,
    this.borderColor,
    this.haptic = false,
    this.semanticsLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? borderRadius;
  final Color? color;
  final Color? borderColor;
  final bool haptic;
  final String? semanticsLabel;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.borderRadius ?? AppRadius.card;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isInteractive = widget.onTap != null || widget.onLongPress != null;

    Widget content = Material(
      color: widget.color ?? Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: widget.borderColor != null
            ? BorderSide(color: widget.borderColor!, width: 1)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: radius,
        onHighlightChanged: isInteractive ? _setPressed : null,
        onTap: widget.onTap == null
            ? null
            : () {
                if (widget.haptic) {
                  HapticFeedback.selectionClick();
                }
                widget.onTap!();
              },
        onLongPress: widget.onLongPress,
        child: widget.child,
      ),
    );

    if (!disableAnimations && isInteractive) {
      content = AnimatedScale(
        scale: _pressed ? 0.975 : 1.0,
        duration: AppMotion.fast,
        curve: AppMotion.decelerate,
        child: content,
      );
    }

    if (widget.semanticsLabel != null) {
      return Semantics(
        label: widget.semanticsLabel,
        button: isInteractive,
        child: content,
      );
    }

    return content;
  }
}
