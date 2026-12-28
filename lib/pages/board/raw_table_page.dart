import 'package:anotador/controllers/stats_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/team_status.dart';
import 'package:anotador/repositories/stats_repository.dart';
import 'package:anotador/routes/routes.dart';
import 'package:anotador/utils/date_helper.dart' as date_helper;
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class RawTablePage extends StatefulWidget {
  static const String routeName = '/RawTablePage';

  final bool embedded;

  const RawTablePage({super.key, this.embedded = false});

  @override
  State<RawTablePage> createState() => _RawTablePageState();
}

class _RawTablePageState extends State<RawTablePage> {
  late final StatsController _statsController;

  @override
  void initState() {
    super.initState();
    _statsController = context.read<StatsController>();
    _statsController.getRawTable();
  }

  @override
  void dispose() {
    if (!widget.embedded) {
      _statsController.cleanup();
    }
    super.dispose();
  }

  bool _hasActiveFilters(Filter? filters) {
    return (filters?.games?.isNotEmpty ?? false) ||
        (filters?.users?.isNotEmpty ?? false);
  }

  Future<void> _onRefresh() {
    HapticFeedback.selectionClick();
    return _statsController.getRawTable();
  }

  void _openFilters() {
    HapticFeedback.selectionClick();
    Navigator.pushNamed(context, Routes.filters);
  }

  void _clearFilters() {
    HapticFeedback.selectionClick();
    _statsController.resetFilters();
  }

  void _showMatchDetail(Stats stats) {
    showAppBottomSheet<void>(
      context: context,
      builder: (_) => _MatchDetailSheet(stats: stats),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bottomClearance = MediaQuery.paddingOf(context).bottom + AppSpacing.lg;

    return Scaffold(
      body: RefreshIndicator.adaptive(
        onRefresh: _onRefresh,
        child: Consumer<StatsController>(
          builder: (context, statsController, _) {
            final rawTable = statsController.rawTable;
            final filters = statsController.filters;
            final hasActiveFilters = _hasActiveFilters(filters);

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverAppBar(
                  pinned: true,
                  automaticallyImplyLeading: false,
                  leading: widget.embedded
                      ? null
                      : IconButton(
                          icon: const Icon(LucideIcons.arrowLeft),
                          tooltip: l10n.back,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                  title: Text(l10n.history),
                  actions: [
                    _FilterActionButton(
                      hasActiveFilters: hasActiveFilters,
                      tooltip: l10n.filters,
                      onPressed: _openFilters,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                ),
                SliverToBoxAdapter(
                  child: AnimatedSize(
                    duration: AppMotion.durationOf(context, AppMotion.medium),
                    curve: AppMotion.emphasized,
                    alignment: Alignment.topCenter,
                    child: hasActiveFilters && filters != null
                        ? _ActiveFiltersStrip(
                            filters: filters,
                            onClear: _clearFilters,
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
                if (rawTable == null)
                  const SliverFillRemaining(
                    child: AppSkeletonCardList(
                      itemCount: 6,
                      itemHeight: 96,
                    ),
                  )
                else if (rawTable.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: AppEmptyState(
                      icon: LucideIcons.history,
                      title: l10n.empty_list(l10n.history),
                      actionLabel: hasActiveFilters
                          ? _localizedLabel(l10n, en: 'Clear filters', es: 'Limpiar filtros')
                          : null,
                      actionIcon: hasActiveFilters ? LucideIcons.rotateCcw : null,
                      onAction: hasActiveFilters ? _clearFilters : null,
                    ),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.xs,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: _PerformanceSummaryCard(rawTable: rawTable),
                    ),
                  ),
                  SliverPadding(
                    padding: AppSpacing.screenHorizontal,
                    sliver: SliverList.separated(
                      itemCount: rawTable.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final stats = rawTable[index];
                        return AppStaggerItem(
                          index: index,
                          child: _MatchHistoryCard(
                            stats: stats,
                            onTap: () => _showMatchDetail(stats),
                          ),
                        );
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(height: bottomClearance),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

String _localizedLabel(
  AppLocalizations l10n, {
  required String en,
  required String es,
}) {
  return l10n.localeName.toLowerCase().startsWith('es') ? es : en;
}

class _FilterActionButton extends StatelessWidget {
  const _FilterActionButton({
    required this.hasActiveFilters,
    required this.tooltip,
    required this.onPressed,
  });

  final bool hasActiveFilters;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotion.durationOf(context, AppMotion.medium);

    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(
            LucideIcons.slidersHorizontal,
            color: hasActiveFilters ? scheme.primary : scheme.onSurface,
          ),
          Positioned(
            right: -3,
            top: -3,
            child: AnimatedScale(
              scale: hasActiveFilters ? 1.0 : 0.0,
              duration: duration,
              curve: AppMotion.emphasized,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: scheme.surface,
                    width: 1.8,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveFiltersStrip extends StatelessWidget {
  const _ActiveFiltersStrip({
    required this.filters,
    required this.onClear,
  });

  final Filter filters;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final games = filters.games ?? const [];
    final users = filters.users ?? const [];

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final game in games)
            _ActiveFilterChip(
              icon: LucideIcons.gamepad2,
              label: game.name,
            ),
          for (final user in users)
            _ActiveFilterChip(
              icon: LucideIcons.users,
              label: user.name,
            ),
          ActionChip(
            avatar: Icon(
              LucideIcons.x,
              size: 14,
              color: scheme.onSurfaceVariant,
            ),
            label: Text(
              _localizedLabel(l10n, en: 'Clear', es: 'Limpiar'),
              style: textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            backgroundColor: scheme.surfaceContainerHigh,
            side: BorderSide.none,
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onPressed: onClear,
          ),
        ],
      ),
    );
  }
}

class _ActiveFilterChip extends StatelessWidget {
  const _ActiveFilterChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: AppRadius.chip,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: scheme.onPrimaryContainer,
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelMedium?.copyWith(
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PerformanceSummaryCard extends StatelessWidget {
  const _PerformanceSummaryCard({required this.rawTable});

  final List<Stats> rawTable;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;

    final totalMatches = rawTable.length;
    final wins = rawTable.where((s) => s.iWon).length;
    final winRate = totalMatches > 0 ? (wins * 100 / totalMatches).round() : 0;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: AppRadius.card,
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.65),
          width: 1,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _SummaryMetric(
                value: '$totalMatches',
                label: _localizedLabel(l10n, en: 'Matches', es: 'Partidas'),
              ),
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              indent: 4,
              endIndent: 4,
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
            Expanded(
              child: _SummaryMetric(
                value: '$wins',
                label: _localizedLabel(l10n, en: 'Wins', es: 'Victorias'),
                valueColor: scheme.primary,
              ),
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              indent: 4,
              endIndent: 4,
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
            Expanded(
              child: _SummaryMetric(
                value: '$winRate%',
                label: _localizedLabel(l10n, en: 'Win rate', es: '% Victoria'),
                valueColor: winRate >= 50 ? scheme.primary : scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.value,
    required this.label,
    this.valueColor,
  });

  final String value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: textTheme.headlineMedium?.copyWith(
                color: valueColor ?? scheme.onSurface,
                fontWeight: FontWeight.w700,
              ).tabular,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchHistoryCard extends StatelessWidget {
  const _MatchHistoryCard({
    required this.stats,
    required this.onTap,
  });

  final Stats stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = scheme.brightness == Brightness.dark;

    final myTeam = stats.teamsResults.where((r) => r.me).firstOrNull;
    final myTeamName = myTeam?.name ?? '';
    final opponents = stats.teamsResults
        .where((r) => !r.me)
        .map((r) => r.name)
        .join(', ');
    final formattedDate = date_helper.DateUtils.instance.getFormattedDate(
      stats.createdAt,
      null,
      'dd/MMM/yy',
    );

    return AppPressable(
      onTap: onTap,
      haptic: true,
      semanticsLabel: '${stats.gameName}, ${stats.scoreLabel}',
      color: isDark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest,
      borderColor: scheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.65),
      borderRadius: AppRadius.card,
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stats.gameName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formattedDate,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ).tabular,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  flex: 0,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 156),
                    child: _ScorePill(
                      scoreLabel: stats.scoreLabel,
                      won: stats.iWon,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: myTeamName,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (opponents.isNotEmpty) ...[
                    TextSpan(
                      text: '  vs  ',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    TextSpan(
                      text: opponents,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _ScorePill extends StatelessWidget {
  const _ScorePill({
    required this.scoreLabel,
    required this.won,
  });

  final String scoreLabel;
  final bool won;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final bg = won ? scheme.primaryContainer : scheme.errorContainer;
    final fg = won ? scheme.onPrimaryContainer : scheme.onErrorContainer;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.chip,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            won ? LucideIcons.trophy : LucideIcons.circleX,
            size: 14,
            color: fg,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              scoreLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelLarge?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ).tabular,
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchDetailSheet extends StatelessWidget {
  const _MatchDetailSheet({required this.stats});

  final Stats stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final formattedDate =
        date_helper.DateUtils.instance.getFormattedDate(stats.createdAt);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.75,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          bottomPadding + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stats.gameName,
                          style: textTheme.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          formattedDate,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ).tabular,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    flex: 0,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 156),
                      child: _ScorePill(
                        scoreLabel: stats.scoreLabel,
                        won: stats.iWon,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            AppSectionHeader(title: l10n.teams),
            Flexible(
              child: SingleChildScrollView(
                child: AppSurfaceGroup(
                  children: [
                    for (final team in stats.teamsResults)
                      _TeamResultRow(team: team),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamResultRow extends StatelessWidget {
  const _TeamResultRow({required this.team});

  final TeamResult team;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isWinner = team.status.id == TeamStatus.WON;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          AppAvatar(
            initial: team.name,
            seedText: team.name,
            size: 36,
            isHighlighted: team.me,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  team.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: team.me || isWinner
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
                if (team.me)
                  Text(
                    l10n.me_tag,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (isWinner) ...[
            Icon(
              LucideIcons.trophy,
              size: 18,
              color: scheme.tertiary,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            '${team.lastScore}',
            style: textTheme.titleMedium?.copyWith(
              color: isWinner ? scheme.primary : scheme.onSurface,
              fontWeight: FontWeight.w700,
            ).tabular,
          ),
        ],
      ),
    );
  }
}
