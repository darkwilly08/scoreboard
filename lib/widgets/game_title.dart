import 'package:anotador/design_system/tokens.dart';
import 'package:anotador/model/team_status.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Column header shared by [TrucoBoard] and [TeamBoard].
///
/// Renders the team name, animated tabular score, optional phase/status badge,
/// and an optional progress bar toward the match target score.
class GameTitle extends StatelessWidget {
  const GameTitle({
    super.key,
    required this.teamName,
    required this.score,
    this.badgeLabel,
    this.badgeBackgroundColor,
    this.badgeForegroundColor,
    this.teamStatusId,
    this.progress,
    this.isDangerProgress = false,
    this.scorePulseListenable,
    this.dense = false,
  });

  final String teamName;
  final int score;
  final String? badgeLabel;
  final Color? badgeBackgroundColor;
  final Color? badgeForegroundColor;
  final int? teamStatusId;
  final double? progress;
  final bool isDangerProgress;
  final ValueListenable<int>? scorePulseListenable;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isWon = teamStatusId == TeamStatus.WON;
    final isLost = teamStatusId == TeamStatus.LOST;

    final Color headerSurface = isWon
        ? scheme.primaryContainer.withValues(alpha: 0.45)
        : isLost
            ? scheme.errorContainer.withValues(alpha: 0.35)
            : scheme.surfaceContainerLow;

    final Color scoreColor = isWon
        ? scheme.primary
        : isLost
            ? scheme.error
            : scheme.onSurface;

    return AnimatedContainer(
      duration: AppMotion.durationOf(context, AppMotion.medium),
      curve: AppMotion.decelerate,
      width: double.infinity,
      decoration: BoxDecoration(
        color: headerSurface,
        border: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
            width: 1,
          ),
        ),
      ),
      padding: dense
          ? const EdgeInsets.fromLTRB(
              2,
              AppSpacing.xs,
              2,
              AppSpacing.xs,
            )
          : const EdgeInsets.fromLTRB(
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.sm,
            ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isWon) ...[
                Icon(
                  LucideIcons.trophy,
                  size: dense ? 11 : 14,
                  color: scheme.primary,
                ),
                SizedBox(width: dense ? 2 : AppSpacing.xxs),
              ] else if (isLost) ...[
                Icon(
                  LucideIcons.ban,
                  size: dense ? 11 : 14,
                  color: scheme.error,
                ),
                SizedBox(width: dense ? 2 : AppSpacing.xxs),
              ],
              Flexible(
                child: Text(
                  teamName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: (dense ? textTheme.labelSmall : textTheme.titleSmall)
                      ?.copyWith(
                    color: isWon
                        ? scheme.onPrimaryContainer
                        : isLost
                            ? scheme.onErrorContainer
                            : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: _ScorePulseWrapper(
              pulseListenable: scorePulseListenable,
              child: _AnimatedTabularScore(
                score: score,
                style: textTheme.displaySmall?.tabular.copyWith(
                  color: scoreColor,
                  height: 1.1,
                ),
              ),
            ),
          ),
          if (badgeLabel != null) ...[
            const SizedBox(height: AppSpacing.xxs + 2),
            AnimatedContainer(
              duration: AppMotion.durationOf(context, AppMotion.medium),
              curve: AppMotion.decelerate,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs + 2,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: badgeBackgroundColor ?? scheme.surfaceContainerHigh,
                borderRadius: AppRadius.chip,
              ),
              child: Text(
                badgeLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: badgeForegroundColor ?? scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
          if (progress != null) ...[
            const SizedBox(height: AppSpacing.xs),
            _ScoreProgressBar(
              progress: progress!.clamp(0.0, 1.0),
              dense: dense,
              fillColor: isLost
                  ? scheme.error
                  : isWon
                      ? scheme.primary
                      : (isDangerProgress && progress! >= 0.75)
                          ? scheme.tertiary
                          : scheme.primary,
            ),
          ],
        ],
      ),
    );
  }
}

class _ScorePulseWrapper extends StatefulWidget {
  const _ScorePulseWrapper({
    required this.pulseListenable,
    required this.child,
  });

  final ValueListenable<int>? pulseListenable;
  final Widget child;

  @override
  State<_ScorePulseWrapper> createState() => _ScorePulseWrapperState();
}

class _ScorePulseWrapperState extends State<_ScorePulseWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.medium,
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.0, end: 1.16)
            .chain(CurveTween(curve: AppMotion.decelerate)),
        weight: 40,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.16, end: 1.0)
            .chain(CurveTween(curve: AppMotion.decelerate)),
        weight: 60,
      ),
    ]).animate(_controller);
    widget.pulseListenable?.addListener(_triggerPulse);
  }

  @override
  void didUpdateWidget(covariant _ScorePulseWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pulseListenable, widget.pulseListenable)) {
      oldWidget.pulseListenable?.removeListener(_triggerPulse);
      widget.pulseListenable?.addListener(_triggerPulse);
    }
  }

  @override
  void dispose() {
    widget.pulseListenable?.removeListener(_triggerPulse);
    _controller.dispose();
    super.dispose();
  }

  void _triggerPulse() {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pulseListenable == null) {
      return widget.child;
    }
    return ScaleTransition(
      scale: _scaleAnimation,
      child: widget.child,
    );
  }
}

class _AnimatedTabularScore extends StatefulWidget {
  const _AnimatedTabularScore({
    required this.score,
    required this.style,
  });

  final int score;
  final TextStyle? style;

  @override
  State<_AnimatedTabularScore> createState() => _AnimatedTabularScoreState();
}

class _AnimatedTabularScoreState extends State<_AnimatedTabularScore> {
  int _direction = 1;

  @override
  void didUpdateWidget(covariant _AnimatedTabularScore oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.score != oldWidget.score) {
      _direction = widget.score >= oldWidget.score ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = AppMotion.durationOf(context, AppMotion.fast);

    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: AppMotion.decelerate,
      switchOutCurve: AppMotion.accelerate,
      transitionBuilder: (child, animation) {
        if (disableAnimations) {
          return child;
        }
        final isIncoming = child.key == ValueKey<int>(widget.score);
        final offsetY = isIncoming ? 0.22 * _direction : -0.22 * _direction;
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset(0, offsetY),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: Text(
        '${widget.score}',
        key: ValueKey<int>(widget.score),
        maxLines: 1,
        style: widget.style,
      ),
    );
  }
}

class _ScoreProgressBar extends StatelessWidget {
  const _ScoreProgressBar({
    required this.progress,
    required this.fillColor,
    this.dense = false,
  });

  final double progress;
  final Color fillColor;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotion.durationOf(context, AppMotion.medium);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: dense ? 3 : AppSpacing.xs),
      child: ClipRRect(
        borderRadius: AppRadius.chip,
        child: SizedBox(
          height: 4,
          width: double.infinity,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: progress),
            duration: duration,
            curve: AppMotion.decelerate,
            builder: (context, value, _) {
              return LinearProgressIndicator(
                value: value,
                minHeight: 4,
                backgroundColor: scheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(fillColor),
              );
            },
          ),
        ),
      ),
    );
  }
}
