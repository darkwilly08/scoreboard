import 'dart:async';
import 'dart:math' as math;

import 'package:anotador/constants/const_variables.dart';
import 'package:anotador/controllers/match_controller.dart';
import 'package:anotador/design_system/tokens.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/team_status.dart';
import 'package:anotador/model/truco/truco_score.dart';
import 'package:anotador/model/truco_game.dart';
import 'package:anotador/utils/audio_helper.dart';
import 'package:anotador/widgets/game_title.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

/// Signature tactile fósforo (matchstick) scoreboard column for Truco matches.
class TrucoBoard extends StatefulWidget {
  const TrucoBoard({
    super.key,
    required this.team,
    this.audioHelper,
  });

  final Team team;
  final AudioHelper? audioHelper;

  @override
  State<TrucoBoard> createState() => _TrucoBoardState();
}

class _TrucoBoardState extends State<TrucoBoard> {
  late final AudioHelper _audioHelper;
  late final bool _ownsAudioHelper;

  @override
  void initState() {
    super.initState();
    _ownsAudioHelper = widget.audioHelper == null;
    _audioHelper = widget.audioHelper ?? AudioHelper();
    if (_ownsAudioHelper) {
      unawaited(
        _audioHelper.preload(const [
          AssetsConstants.pointAdded,
          AssetsConstants.pointRemoved,
        ]),
      );
    }
  }

  @override
  void dispose() {
    if (_ownsAudioHelper) {
      unawaited(_audioHelper.dispose());
    }
    super.dispose();
  }

  Future<void> _playSound(String asset) async {
    try {
      await _audioHelper.playLocal(asset);
    } catch (_) {
      // Ignore audio playback issues on headless or muted devices.
    }
  }

  void _handleAddPoint() {
    final game = widget.team.match?.game;
    if (game == null) return;
    if (widget.team.status.id != TeamStatus.PLAYING ||
        widget.team.lastScore >= game.targetScore) {
      return;
    }

    final controller = context.read<MatchController>();
    HapticFeedback.lightImpact();
    unawaited(_playSound(AssetsConstants.pointAdded));
    final persistFuture = controller.addResult(widget.team, 1);
    setState(() {});
    unawaited(persistFuture);
  }

  void _handleRemovePoint() {
    if (widget.team.lastScore <= 0) return;

    final controller = context.read<MatchController>();
    HapticFeedback.selectionClick();
    unawaited(_playSound(AssetsConstants.pointRemoved));
    final persistFuture = controller.removeLatestResult(widget.team);
    setState(() {});
    unawaited(persistFuture);
  }

  (String, String) _resolveHalfLabels(AppLocalizations l10n) {
    final parts = l10n.bad_plus_good.split('+');
    if (parts.length == 2) {
      return (parts[0].trim(), parts[1].trim());
    }
    return ('Malas', 'Buenas');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final game = widget.team.match!.game as TrucoGame;
    final scoreInfo = game.scoreInfo;
    final currentScore = widget.team.lastScore;
    final areGood = widget.team.areGood();
    final (badLabel, goodLabel) = _resolveHalfLabels(l10n);

    final String? phaseBadge = areGood == null
        ? null
        : (areGood ? goodLabel : badLabel);
    final Color? phaseBg = areGood == null
        ? null
        : (areGood ? scheme.tertiaryContainer : scheme.surfaceContainerHigh);
    final Color? phaseFg = areGood == null
        ? null
        : (areGood ? scheme.onTertiaryContainer : scheme.onSurfaceVariant);

    final canAdd = widget.team.status.id == TeamStatus.PLAYING &&
        currentScore < game.targetScore;

    return Column(
      children: [
        GameTitle(
          teamName: widget.team.name,
          score: currentScore,
          badgeLabel: phaseBadge,
          badgeBackgroundColor: phaseBg,
          badgeForegroundColor: phaseFg,
          teamStatusId: widget.team.status.id,
        ),
        Expanded(
          child: Semantics(
            button: canAdd,
            label: '${widget.team.name}: $currentScore / ${game.targetScore}. +1',
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: canAdd ? _handleAddPoint : null,
                splashFactory: NoSplash.splashFactory,
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                hoverColor: Colors.transparent,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final minNeededHeight =
                        scoreInfo.squareQuantity * 34.0 +
                            (game.twoHalves ? 32.0 : 16.0);
                    final canvasWidget = _TrucoMatchstickCanvas(
                      score: currentScore,
                      scoreInfo: scoreInfo,
                      twoHalves: game.twoHalves,
                      inSecondHalf: areGood == true,
                    );

                    if (constraints.maxHeight < minNeededHeight) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: SizedBox(
                          height: minNeededHeight,
                          width: constraints.maxWidth,
                          child: canvasWidget,
                        ),
                      );
                    }

                    return SizedBox.expand(child: canvasWidget);
                  },
                ),
              ),
            ),
          ),
        ),
        _TrucoUndoBar(
          enabled: currentScore > 0,
          teamName: widget.team.name,
          onPressed: _handleRemovePoint,
        ),
      ],
    );
  }
}

class _TrucoMatchstickCanvas extends StatelessWidget {
  const _TrucoMatchstickCanvas({
    required this.score,
    required this.scoreInfo,
    required this.twoHalves,
    required this.inSecondHalf,
  });

  final int score;
  final TrucoScore scoreInfo;
  final bool twoHalves;
  final bool inSecondHalf;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotion.durationOf(context, AppMotion.fast);

    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: score.toDouble()),
        duration: duration,
        curve: AppMotion.decelerate,
        builder: (context, animatedPoints, _) {
          return CustomPaint(
            painter: _TrucoMatchsticksPainter(
              animatedPoints: animatedPoints,
              scoreInfo: scoreInfo,
              twoHalves: twoHalves,
              inSecondHalf: inSecondHalf,
              scheme: scheme,
            ),
          );
        },
      ),
    );
  }
}

class _TrucoMatchsticksPainter extends CustomPainter {
  const _TrucoMatchsticksPainter({
    required this.animatedPoints,
    required this.scoreInfo,
    required this.twoHalves,
    required this.inSecondHalf,
    required this.scheme,
  });

  final double animatedPoints;
  final TrucoScore scoreInfo;
  final bool twoHalves;
  final bool inSecondHalf;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final totalSquares = scoreInfo.squareQuantity;
    if (totalSquares <= 0) return;

    final pointsPerSquare = scoreInfo.pointsBySquare;
    final halfIndex = twoHalves ? totalSquares ~/ 2 : -1;

    const double verticalMargin = 14.0;
    final double dividerAllowance = twoHalves ? 24.0 : 0.0;
    final int gapCount = math.max(0, totalSquares - 1 - (twoHalves ? 1 : 0));

    final double tentativeHeight =
        (size.height - verticalMargin * 2 - dividerAllowance) /
            (totalSquares + gapCount * 0.28);
    final double maxFromWidth = size.width * 0.56;
    final double squareSize =
        math.min(tentativeHeight, maxFromWidth).clamp(24.0, 68.0);
    final double squareGap = (squareSize * 0.26).clamp(8.0, 18.0);
    final double dividerSpace = twoHalves ? math.max(20.0, squareGap * 1.8) : 0.0;

    final double totalContentHeight =
        totalSquares * squareSize + gapCount * squareGap + dividerSpace;
    double currentTop = math.max(
      verticalMargin,
      (size.height - totalContentHeight) / 2,
    );
    final double left = (size.width - squareSize) / 2;

    final Color shaftColor = Color.lerp(
      scheme.onSurface,
      scheme.tertiary,
      0.24,
    )!;
    final Color headColor = scheme.tertiary;
    final Color headHighlight = scheme.onTertiary.withValues(alpha: 0.35);
    final Color ghostColor = scheme.outlineVariant.withValues(alpha: 0.32);
    final Color completedFill = scheme.primaryContainer.withValues(alpha: 0.22);

    final double stickThickness = (squareSize * 0.095).clamp(2.8, 5.4);
    final Paint ghostPaint = Paint()
      ..color = ghostColor
      ..strokeWidth = stickThickness * 0.72
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final Paint shaftPaint = Paint()
      ..color = shaftColor
      ..strokeWidth = stickThickness
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final Paint headPaint = Paint()
      ..color = headColor
      ..style = PaintingStyle.fill;

    final Paint highlightPaint = Paint()
      ..color = headHighlight
      ..style = PaintingStyle.fill;

    final Paint completedBoxPaint = Paint()
      ..color = completedFill
      ..style = PaintingStyle.fill;

    for (int squareIdx = 0; squareIdx < totalSquares; squareIdx++) {
      if (twoHalves && squareIdx == halfIndex) {
        final double dividerY = currentTop + dividerSpace / 2;
        _paintHalfDivider(canvas, size.width, dividerY);
        currentTop += dividerSpace;
      }

      final Rect rect = Rect.fromLTWH(left, currentTop, squareSize, squareSize);
      final double squareStartPoints = (squareIdx * pointsPerSquare).toDouble();
      final double filledInSquare =
          (animatedPoints - squareStartPoints).clamp(0.0, pointsPerSquare.toDouble());

      if (filledInSquare >= pointsPerSquare - 0.02) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect.deflate(stickThickness * 0.6),
            Radius.circular(squareSize * 0.12),
          ),
          completedBoxPaint,
        );
      }

      final List<(Offset, Offset)> sticks = _sticksForSquare(
        rect,
        pointsPerSquare,
        stickThickness,
      );

      // Draw faint ghost guides for every stick slot in this square.
      for (final (start, end) in sticks) {
        canvas.drawLine(start, end, ghostPaint);
      }

      // Draw active matchsticks with smooth fractional growth for the latest stick.
      for (int i = 0; i < sticks.length; i++) {
        final double stickProgress = (filledInSquare - i).clamp(0.0, 1.0);
        if (stickProgress <= 0.001) continue;

        final (start, end) = sticks[i];
        final Offset currentEnd = Offset.lerp(start, end, stickProgress)!;

        canvas.drawLine(start, currentEnd, shaftPaint);
        _paintMatchHead(
          canvas,
          start: start,
          tip: currentEnd,
          thickness: stickThickness,
          scale: stickProgress,
          headPaint: headPaint,
          highlightPaint: highlightPaint,
        );
      }

      currentTop += squareSize;
      if (squareIdx < totalSquares - 1 &&
          !(twoHalves && squareIdx + 1 == halfIndex)) {
        currentTop += squareGap;
      }
    }
  }

  List<(Offset, Offset)> _sticksForSquare(
    Rect rect,
    int pointsPerSquare,
    double stroke,
  ) {
    final double inset = stroke * 0.85;
    final double diagInset = stroke * 1.45;

    final Offset tl = rect.topLeft;
    final Offset tr = rect.topRight;
    final Offset br = rect.bottomRight;
    final Offset bl = rect.bottomLeft;

    final List<(Offset, Offset)> allSticks = [
      // 1. Left vertical (bottom -> top)
      (Offset(tl.dx, bl.dy - inset), Offset(tl.dx, tl.dy + inset)),
      // 2. Top horizontal (left -> right)
      (Offset(tl.dx + inset, tl.dy), Offset(tr.dx - inset, tr.dy)),
      // 3. Right vertical (top -> bottom)
      (Offset(tr.dx, tr.dy + inset), Offset(br.dx, br.dy - inset)),
      // 4. Bottom horizontal (right -> left)
      (Offset(br.dx - inset, br.dy), Offset(bl.dx + inset, bl.dy)),
      // 5. Diagonal (bottom-left -> top-right)
      (
        Offset(bl.dx + diagInset, bl.dy - diagInset),
        Offset(tr.dx - diagInset, tr.dy + diagInset),
      ),
    ];

    return allSticks.take(pointsPerSquare.clamp(1, 5)).toList(growable: false);
  }

  void _paintMatchHead(
    Canvas canvas, {
    required Offset start,
    required Offset tip,
    required double thickness,
    required double scale,
    required Paint headPaint,
    required Paint highlightPaint,
  }) {
    final double dx = tip.dx - start.dx;
    final double dy = tip.dy - start.dy;
    final double angle = math.atan2(dy, dx);

    final double headLength = thickness * 2.15 * scale;
    final double headWidth = thickness * 1.48 * scale;

    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(angle);

    final Rect bulbRect = Rect.fromCenter(
      center: Offset(-headLength * 0.15, 0),
      width: headLength,
      height: headWidth,
    );
    canvas.drawOval(bulbRect, headPaint);

    final Rect glintRect = Rect.fromCenter(
      center: Offset(-headLength * 0.05, -headWidth * 0.16),
      width: headLength * 0.42,
      height: headWidth * 0.26,
    );
    canvas.drawOval(glintRect, highlightPaint);
    canvas.restore();
  }

  void _paintHalfDivider(Canvas canvas, double width, double y) {
    final double horizontalPad = width * 0.12;
    final double centerX = width / 2;
    const double diamondRadius = 3.5;

    final Paint linePaint = Paint()
      ..color = inSecondHalf
          ? scheme.tertiary.withValues(alpha: 0.55)
          : scheme.outlineVariant.withValues(alpha: 0.85)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(horizontalPad, y),
      Offset(centerX - diamondRadius * 2.4, y),
      linePaint,
    );
    canvas.drawLine(
      Offset(centerX + diamondRadius * 2.4, y),
      Offset(width - horizontalPad, y),
      linePaint,
    );

    final Path diamond = Path()
      ..moveTo(centerX, y - diamondRadius)
      ..lineTo(centerX + diamondRadius, y)
      ..lineTo(centerX, y + diamondRadius)
      ..lineTo(centerX - diamondRadius, y)
      ..close();

    final Paint accentPaint = Paint()
      ..color = inSecondHalf ? scheme.tertiary : scheme.outlineVariant
      ..style = PaintingStyle.fill;

    canvas.drawPath(diamond, accentPaint);
  }

  @override
  bool shouldRepaint(covariant _TrucoMatchsticksPainter oldDelegate) {
    return oldDelegate.animatedPoints != animatedPoints ||
        oldDelegate.scoreInfo.points != scoreInfo.points ||
        oldDelegate.scoreInfo.pointsBySquare != scoreInfo.pointsBySquare ||
        oldDelegate.twoHalves != twoHalves ||
        oldDelegate.inSecondHalf != inSecondHalf ||
        oldDelegate.scheme != scheme;
  }
}

class _TrucoUndoBar extends StatelessWidget {
  const _TrucoUndoBar({
    required this.enabled,
    required this.teamName,
    required this.onPressed,
  });

  final bool enabled;
  final String teamName;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: Semantics(
          button: enabled,
          label: '$teamName -1',
          child: FilledButton.tonal(
            onPressed: enabled ? onPressed : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size(76, 48),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.chip,
              ),
              backgroundColor: scheme.surfaceContainerHigh,
              foregroundColor: scheme.onSurface,
              disabledBackgroundColor:
                  scheme.surfaceContainerLow.withValues(alpha: 0.7),
              disabledForegroundColor:
                  scheme.onSurfaceVariant.withValues(alpha: 0.38),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.minus, size: 18),
                const SizedBox(width: AppSpacing.xxs),
                Text(
                  '1',
                  style: textTheme.labelLarge?.tabular,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
