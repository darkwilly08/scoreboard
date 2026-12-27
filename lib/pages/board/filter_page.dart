import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/controllers/stats_controller.dart';
import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/model/user.dart';
import 'package:anotador/repositories/stats_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class FilterPage extends StatefulWidget {
  static const String routeName = '/filterPage';

  const FilterPage({super.key});

  @override
  State<FilterPage> createState() => _FilterPageState();
}

class _FilterPageState extends State<FilterPage> {
  late final StatsController _statsController;
  late final List<Game> _games;
  late final Set<Game> _gamesSelected;
  late final Set<User> _playersSelected;

  @override
  void initState() {
    super.initState();
    _statsController = context.read<StatsController>();
    final gameController = context.read<GameController>();
    final userController = context.read<UserController>();

    userController.initPlayerList();
    _games = gameController.games ?? [];
    _gamesSelected = _statsController.filters?.games?.toSet() ?? <Game>{};
    _playersSelected = _statsController.filters?.users?.toSet() ?? <User>{};
  }

  bool get _hasAnySelection =>
      _gamesSelected.isNotEmpty || _playersSelected.isNotEmpty;

  bool _isGameSelected(Game game) {
    return _gamesSelected.any(
      (g) => (g.id != null && game.id != null)
          ? g.id == game.id
          : identical(g, game),
    );
  }

  void _toggleGame(Game game, bool selected) {
    HapticFeedback.selectionClick();
    setState(() {
      if (selected) {
        if (!_isGameSelected(game)) {
          _gamesSelected.add(game);
        }
      } else {
        _gamesSelected.removeWhere(
          (g) => (g.id != null && game.id != null)
              ? g.id == game.id
              : identical(g, game),
        );
      }
    });
  }

  void _togglePlayer(User player, bool selected) {
    HapticFeedback.selectionClick();
    setState(() {
      if (selected) {
        _playersSelected.add(player);
      } else {
        _playersSelected.remove(player);
      }
    });
  }

  void _clearAll() {
    HapticFeedback.selectionClick();
    setState(() {
      _gamesSelected.clear();
      _playersSelected.clear();
    });
  }

  void _saveFilters() {
    HapticFeedback.lightImpact();
    _statsController.updateFilters(
      Filter(
        games: _gamesSelected.toList(),
        users: _playersSelected.toList(),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final games = context.watch<GameController>().games ?? _games;
    final clearTooltip =
        l10n.localeName.toLowerCase().startsWith('es') ? 'Limpiar' : 'Clear';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          tooltip: l10n.back,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l10n.filters),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.rotateCcw),
            tooltip: clearTooltip,
            onPressed: _hasAnySelection ? _clearAll : null,
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppSectionHeader(
              title: l10n.games,
              trailing: _gamesSelected.isNotEmpty
                  ? _SelectionCountPill(count: _gamesSelected.length)
                  : null,
            ),
            const SizedBox(height: AppSpacing.xs),
            if (games.isEmpty)
              _EmptyFilterSectionHint(
                message: l10n.empty_list(l10n.games),
              )
            else
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final game in games)
                    FilterChip(
                      label: Text(
                        game.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      selected: _isGameSelected(game),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onSelected: (selected) => _toggleGame(game, selected),
                    ),
                ],
              ),
            const SizedBox(height: AppSpacing.lg),
            Consumer<UserController>(
              builder: (context, userController, _) {
                final allPlayers = userController.players;
                final favoritePlayers = allPlayers
                    ?.where((p) => p.favorite && p.id != null && p.id! > 0)
                    .toList(growable: false);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSectionHeader(
                      title: l10n.players,
                      trailing: _playersSelected.isNotEmpty
                          ? _SelectionCountPill(count: _playersSelected.length)
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (favoritePlayers == null)
                      const _FilterChipsSkeleton()
                    else if (favoritePlayers.isEmpty)
                      _EmptyFilterSectionHint(
                        message: l10n.empty_list(l10n.players),
                      )
                    else
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final player in favoritePlayers)
                            FilterChip(
                              avatar: _playersSelected.contains(player)
                                  ? null
                                  : AppAvatar(
                                      initial: player.initial,
                                      seedText: player.name,
                                      size: 22,
                                    ),
                              label: Text(
                                player.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              selected: _playersSelected.contains(player),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.padded,
                              onSelected: (selected) =>
                                  _togglePlayer(player, selected),
                            ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(
              top: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.55),
                width: 1,
              ),
            ),
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saveFilters,
              child: Text(l10n.save),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionCountPill extends StatelessWidget {
  const _SelectionCountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return AnimatedSwitcher(
      duration: AppMotion.durationOf(context, AppMotion.fast),
      child: Container(
        key: ValueKey<int>(count),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: AppRadius.chip,
        ),
        child: Text(
          '$count',
          style: textTheme.labelSmall?.copyWith(
            color: scheme.onPrimaryContainer,
          ).tabular,
        ),
      ),
    );
  }
}

class _EmptyFilterSectionHint extends StatelessWidget {
  const _EmptyFilterSectionHint({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      child: Text(
        message,
        style: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _FilterChipsSkeleton extends StatelessWidget {
  const _FilterChipsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        AppSkeletonBox(width: 92, height: 36, borderRadius: AppRadius.chip),
        AppSkeletonBox(width: 112, height: 36, borderRadius: AppRadius.chip),
        AppSkeletonBox(width: 84, height: 36, borderRadius: AppRadius.chip),
        AppSkeletonBox(width: 104, height: 36, borderRadius: AppRadius.chip),
      ],
    );
  }
}
