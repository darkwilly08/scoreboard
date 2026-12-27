import 'package:anotador/design_system/tokens.dart';
import 'package:flutter/material.dart';

/// Layout-matched shimmer skeleton placeholder that respects OS reduced motion
/// and adapts automatically to light & dark M3 tonal surfaces.
class AppSkeletonBox extends StatefulWidget {
  const AppSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius,
  });

  final double? width;
  final double height;
  final BorderRadius? borderRadius;

  @override
  State<AppSkeletonBox> createState() => _AppSkeletonBoxState();
}

class _AppSkeletonBoxState extends State<AppSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final radius = widget.borderRadius ?? BorderRadius.circular(AppRadius.sm);

    if (disableAnimations) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: radius,
        ),
      );
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final color = Color.lerp(
            scheme.surfaceContainer,
            scheme.surfaceContainerHighest,
            Curves.easeInOut.transform(_controller.value),
          );
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: radius,
            ),
          );
        },
      ),
    );
  }
}

/// Circular skeleton placeholder for avatars and icon slots.
class AppSkeletonCircle extends StatelessWidget {
  const AppSkeletonCircle({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return AppSkeletonBox(
      width: size,
      height: size,
      borderRadius: BorderRadius.circular(AppRadius.pill),
    );
  }
}

/// Card-shaped skeleton matching list items across Games, Players, and History.
class AppSkeletonCardList extends StatelessWidget {
  const AppSkeletonCardList({
    super.key,
    this.itemCount = 5,
    this.itemHeight = 84,
    this.showLeadingCircle = false,
  });

  final int itemCount;
  final double itemHeight;
  final bool showLeadingCircle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + AppSpacing.lg;

    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        bottomPadding,
      ),
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        return Container(
          height: itemHeight,
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: AppRadius.card,
          ),
          child: Row(
            children: [
              if (showLeadingCircle) ...[
                const AppSkeletonCircle(size: 44),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSkeletonBox(
                      width: 140 + (index % 3) * 32,
                      height: 16,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppSkeletonBox(
                      width: 96 + (index % 2) * 24,
                      height: 12,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              const AppSkeletonBox(
                width: 44,
                height: 44,
                borderRadius: BorderRadius.all(Radius.circular(14)),
              ),
            ],
          ),
        );
      },
    );
  }
}
