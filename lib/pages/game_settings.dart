import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/model/generala_game.dart';
import 'package:anotador/model/truco_game.dart';
import 'package:anotador/widgets/snackbars.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class GameSettings extends StatefulWidget {
  static const String routeName = '/gameSettings';

  final bool isNew;

  const GameSettings({
    super.key,
    this.isNew = false,
  });

  @override
  State<GameSettings> createState() => _GameSettingsState();
}

class _GameSettingsState extends State<GameSettings> {
  late Game _selectedGame;
  late bool _isNew;
  bool _isSaving = false;

  Game get _currentGame => _isNew
      ? _selectedGame
      : (context.read<GameController>().selectedGame ?? _selectedGame);

  @override
  void initState() {
    super.initState();
    final gameController = context.read<GameController>();
    if (!widget.isNew && gameController.selectedGame != null) {
      _selectedGame = gameController.selectedGame!;
      _isNew = false;
    } else {
      _isNew = true;
      _selectedGame = gameController.createEmptyGame('');
      gameController.setSelected(_selectedGame);
    }
  }

  Future<void> _editGameName() async {
    final l10n = AppLocalizations.of(context)!;
    final gameController = context.read<GameController>();
    final game = _currentGame;

    final raw = await showAppInputSheet(
      context: context,
      title: l10n.game_name,
      initialValue: game.name,
      isNumber: false,
    );
    if (raw == null || !mounted) return;

    final trimmed = raw.trim();
    if (_isNew) {
      setState(() => _selectedGame.name = trimmed);
      return;
    }

    if (trimmed.isEmpty) {
      HapticFeedback.heavyImpact();
      showErrorSnackBar(context, l10n.game_name_missing);
      return;
    }
    await gameController.updateGameName(trimmed);
  }

  Future<void> _editTargetScore() async {
    final l10n = AppLocalizations.of(context)!;
    final gameController = context.read<GameController>();
    final game = _currentGame;

    final raw = await showAppInputSheet(
      context: context,
      title: l10n.target_score,
      initialValue: game.targetScore.toString(),
      isNumber: true,
    );
    if (raw == null || !mounted) return;

    final score = int.tryParse(raw.trim());
    if (score == null || score <= 0) return;

    if (_isNew) {
      setState(() {
        _selectedGame.targetScore = score;
        gameController.recalculateNp(_selectedGame);
      });
    } else {
      await gameController.updateTargetScore(score);
    }
  }

  void _toggleTargetScoreWins(bool value) {
    final gameController = context.read<GameController>();
    if (_isNew) {
      setState(() => _selectedGame.targetScoreWins = value);
    } else {
      gameController.updateTargetScoreWins(value);
    }
  }

  void _toggleNegativeAllowed(bool value) {
    final gameController = context.read<GameController>();
    if (_isNew) {
      setState(() => _selectedGame.isNegativeAllowed = value);
    } else {
      gameController.updateNegativeAllowed(value);
    }
  }

  Future<void> _editNpMin() async {
    final l10n = AppLocalizations.of(context)!;
    final gameController = context.read<GameController>();
    final game = _currentGame;

    final raw = await showAppInputSheet(
      context: context,
      title: l10n.np_min_title,
      subtitle: l10n.np_min_description,
      initialValue: (game.npMinVal ?? 0).toString(),
      isNumber: true,
    );
    if (raw == null || !mounted) return;

    final minVal = int.tryParse(raw.trim());
    if (minVal == null) return;

    if (game.npMaxVal != null && game.npMaxVal! <= minVal) {
      HapticFeedback.heavyImpact();
      showErrorSnackBar(context, l10n.np_min_error(game.npMaxVal!));
      return;
    }

    if (_isNew) {
      setState(() {
        _selectedGame.npMinVal = minVal;
        gameController.recalculateNp(_selectedGame);
      });
    } else {
      await gameController.updateNpMin(minVal);
    }
  }

  Future<void> _editNpStep() async {
    final l10n = AppLocalizations.of(context)!;
    final gameController = context.read<GameController>();
    final game = _currentGame;

    final raw = await showAppInputSheet(
      context: context,
      title: l10n.np_step_title,
      subtitle: l10n.np_step_description,
      initialValue: (game.npStep ?? 1).toString(),
      isNumber: true,
    );
    if (raw == null || !mounted) return;

    final step = int.tryParse(raw.trim());
    if (step == null) return;

    if (step <= 0) {
      HapticFeedback.heavyImpact();
      showErrorSnackBar(context, l10n.np_step_error);
      return;
    }

    if (_isNew) {
      setState(() {
        _selectedGame.npStep = step;
        gameController.recalculateNp(_selectedGame);
      });
    } else {
      await gameController.updateNpStep(step);
    }
  }

  Future<void> _editNpMax() async {
    final l10n = AppLocalizations.of(context)!;
    final gameController = context.read<GameController>();
    final game = _currentGame;

    final raw = await showAppInputSheet(
      context: context,
      title: l10n.np_max_title,
      subtitle: l10n.np_max_description,
      initialValue: (game.npMaxVal ?? game.targetScore).toString(),
      isNumber: true,
    );
    if (raw == null || !mounted) return;

    final maxVal = int.tryParse(raw.trim());
    if (maxVal == null) return;

    if (game.targetScore < maxVal) {
      HapticFeedback.heavyImpact();
      showErrorSnackBar(
        context,
        l10n.np_max_error(game.targetScore),
      );
      return;
    }

    if (_isNew) {
      setState(() {
        _selectedGame.npMaxVal = maxVal;
        gameController.recalculateNp(_selectedGame);
      });
    } else {
      await gameController.updateNpMax(maxVal);
    }
  }

  Future<void> _onSaveNewGame() async {
    if (_isSaving) return;
    final l10n = AppLocalizations.of(context)!;

    if (_selectedGame.name.trim().isEmpty) {
      HapticFeedback.heavyImpact();
      showErrorSnackBar(context, l10n.game_name_missing);
      return;
    }

    setState(() => _isSaving = true);
    try {
      HapticFeedback.lightImpact();
      await context.read<GameController>().addGame(_selectedGame);
      if (!mounted) return;
      Navigator.pop(context);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          tooltip: l10n.back,
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          _isNew ? l10n.new_game : l10n.customize_game,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Consumer<GameController>(
            builder: (context, gameController, _) {
              final game = _isNew
                  ? _selectedGame
                  : (gameController.selectedGame ?? _selectedGame);

              if (game is GeneralaGame) {
                return ListView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.xl + bottomPadding,
                  ),
                  children: [
                    _LayoutModeSection(
                      title: l10n.generala_sheet_layout,
                      isDense: gameController.generalaDenseGrid,
                      onChanged: (dense) {
                        HapticFeedback.selectionClick();
                        gameController.setGeneralaDenseGrid(dense);
                      },
                    ),
                  ],
                );
              }

              return ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  _isNew ? AppSpacing.xl : AppSpacing.xl + bottomPadding,
                ),
                children: [
                  _BasicSettingsSection(
                    gameName: game.name,
                    onEditName: _editGameName,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _RulesSettingsSection(
                    targetScore: game.targetScore,
                    targetScoreWins: game.targetScoreWins,
                    isNegativeAllowed: game.isNegativeAllowed,
                    onEditTargetScore: _editTargetScore,
                    onToggleTargetScoreWins: _toggleTargetScoreWins,
                    onToggleNegativeAllowed: _toggleNegativeAllowed,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _NumberPickerSettingsSection(
                    minValue: game.npMinVal ?? 0,
                    stepValue: game.npStep ?? 1,
                    maxValue: game.npMaxVal ?? game.targetScore,
                    onEditMin: _editNpMin,
                    onEditStep: _editNpStep,
                    onEditMax: _editNpMax,
                  ),
                  if (game is! TrucoGame) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _LayoutModeSection(
                      title: l10n.board_layout_label,
                      isDense: gameController.boardDenseGrid,
                      onChanged: (dense) {
                        HapticFeedback.selectionClick();
                        gameController.setBoardDenseGrid(dense);
                      },
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: _isNew
          ? _NewGameActionBar(
              isSaving: _isSaving,
              onCancel: () => Navigator.pop(context),
              onSave: _onSaveNewGame,
            )
          : null,
    );
  }
}

class _LayoutModeSection extends StatelessWidget {
  const _LayoutModeSection({
    required this.title,
    required this.isDense,
    required this.onChanged,
  });

  final String title;
  final bool isDense;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(title: title),
        AppSurfaceGroup(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment<bool>(
                        value: false,
                        icon: const Icon(LucideIcons.columns3, size: 16),
                        label: Text(
                          l10n.generala_view_scrollable,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        icon: const Icon(LucideIcons.layoutGrid, size: 16),
                        label: Text(
                          l10n.generala_view_full_grid,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    selected: {isDense},
                    onSelectionChanged: (selection) {
                      if (selection.isNotEmpty) {
                        onChanged(selection.first);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.generala_dense_subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BasicSettingsSection extends StatelessWidget {
  const _BasicSettingsSection({
    required this.gameName,
    required this.onEditName,
  });

  final String gameName;
  final VoidCallback onEditName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(title: l10n.basic),
        AppSurfaceGroup(
          children: [
            AppSettingsRow(
              icon: LucideIcons.dices,
              title: l10n.game_name,
              value: gameName.trim().isEmpty ? l10n.new_game : gameName,
              onTap: onEditName,
            ),
          ],
        ),
      ],
    );
  }
}

class _RulesSettingsSection extends StatelessWidget {
  const _RulesSettingsSection({
    required this.targetScore,
    required this.targetScoreWins,
    required this.isNegativeAllowed,
    required this.onEditTargetScore,
    required this.onToggleTargetScoreWins,
    required this.onToggleNegativeAllowed,
  });

  final int targetScore;
  final bool targetScoreWins;
  final bool isNegativeAllowed;
  final VoidCallback onEditTargetScore;
  final ValueChanged<bool> onToggleTargetScoreWins;
  final ValueChanged<bool> onToggleNegativeAllowed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(title: l10n.rules),
        AppSurfaceGroup(
          children: [
            AppSettingsRow(
              icon: LucideIcons.flag,
              title: l10n.target_score,
              value: targetScore.toString(),
              onTap: onEditTargetScore,
            ),
            AppSwitchRow(
              icon: LucideIcons.trophy,
              title: l10n.target_score_wins,
              value: targetScoreWins,
              onChanged: onToggleTargetScoreWins,
            ),
            AppSwitchRow(
              icon: LucideIcons.minus,
              title: l10n.is_negative_allowed,
              value: isNegativeAllowed,
              onChanged: onToggleNegativeAllowed,
            ),
          ],
        ),
      ],
    );
  }
}

class _NumberPickerSettingsSection extends StatelessWidget {
  const _NumberPickerSettingsSection({
    required this.minValue,
    required this.stepValue,
    required this.maxValue,
    required this.onEditMin,
    required this.onEditStep,
    required this.onEditMax,
  });

  final int minValue;
  final int stepValue;
  final int maxValue;
  final VoidCallback onEditMin;
  final VoidCallback onEditStep;
  final VoidCallback onEditMax;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(title: l10n.np_title),
        AppSurfaceGroup(
          children: [
            AppSettingsRow(
              icon: LucideIcons.arrowDown,
              title: l10n.min,
              subtitle: l10n.np_min_description,
              value: minValue.toString(),
              onTap: onEditMin,
            ),
            AppSettingsRow(
              icon: LucideIcons.arrowUpDown,
              title: l10n.step,
              subtitle: l10n.np_step_description,
              value: stepValue.toString(),
              onTap: onEditStep,
            ),
            AppSettingsRow(
              icon: LucideIcons.arrowUp,
              title: l10n.max,
              subtitle: l10n.np_max_description,
              value: maxValue.toString(),
              onTap: onEditMax,
            ),
          ],
        ),
      ],
    );
  }
}

class _NewGameActionBar extends StatelessWidget {
  const _NewGameActionBar({
    required this.isSaving,
    required this.onCancel,
    required this.onSave,
  });

  final bool isSaving;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.4),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Align(
          heightFactor: 1,
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isSaving ? null : onCancel,
                      child: Text(
                        l10n.cancel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: isSaving ? null : onSave,
                      child: isSaving
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onSurface.withValues(alpha: 0.38),
                              ),
                            )
                          : Text(
                              l10n.save,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
