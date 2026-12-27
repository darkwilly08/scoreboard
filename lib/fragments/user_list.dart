import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class PlayerTile extends StatelessWidget {
  final User user;
  final void Function(User user, bool isSelected)? onItemTapped;
  final void Function(User user)? onFavoriteIconTapped;
  final bool? isTapped;

  const PlayerTile({
    super.key,
    required this.user,
    required this.onItemTapped,
    this.onFavoriteIconTapped,
    this.isTapped,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;
    final isDark = scheme.brightness == Brightness.dark;
    final isPickerMode = onFavoriteIconTapped == null;
    final isSelected = isTapped ?? false;

    final Color surfaceColor;
    final Color borderColor;
    if (isPickerMode && isSelected) {
      surfaceColor = scheme.primaryContainer.withValues(alpha: 0.45);
      borderColor = scheme.primary.withValues(alpha: 0.65);
    } else {
      surfaceColor =
          isDark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest;
      borderColor =
          scheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.65);
    }

    return Semantics(
      selected: isPickerMode ? isSelected : null,
      child: AppPressable(
        borderRadius: BorderRadius.circular(AppRadius.md),
        color: surfaceColor,
        borderColor: borderColor,
        haptic: true,
        onTap: onItemTapped == null
            ? null
            : () => onItemTapped!(user, !isSelected),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              isPickerMode ? AppSpacing.md : AppSpacing.xs,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                AppAvatar(
                  initial: user.initial,
                  seedText: user.name,
                  size: 44,
                  isHighlighted: user.isOwner,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                color: isPickerMode && isSelected
                                    ? scheme.onPrimaryContainer
                                    : scheme.onSurface,
                              ),
                            ),
                          ),
                          if (user.isOwner) ...[
                            const SizedBox(width: AppSpacing.xs),
                            _OwnerBadge(label: l10n.me_tag),
                          ],
                        ],
                      ),
                      if (user.matchCount > 0) ...[
                        const SizedBox(height: 2),
                        _MatchCountMeta(count: user.matchCount),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                if (!isPickerMode)
                  _FavoriteToggleButton(
                    isFavorite: user.favorite,
                    tooltip: l10n.favorite,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onFavoriteIconTapped!(user);
                    },
                  )
                else
                  _SelectionCircle(isSelected: isSelected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OwnerBadge extends StatelessWidget {
  const _OwnerBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: AppRadius.chip,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.labelSmall?.copyWith(
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

class _MatchCountMeta extends StatelessWidget {
  const _MatchCountMeta({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          LucideIcons.trophy,
          size: 12,
          color: scheme.onSurfaceVariant,
        ),
        const SizedBox(width: AppSpacing.xxs),
        Text(
          '$count',
          style: textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ).tabular,
        ),
      ],
    );
  }
}

class _FavoriteToggleButton extends StatelessWidget {
  const _FavoriteToggleButton({
    required this.isFavorite,
    required this.tooltip,
    required this.onPressed,
  });

  final bool isFavorite;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotion.durationOf(context, AppMotion.fast);

    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: AnimatedSwitcher(
        duration: duration,
        switchInCurve: AppMotion.decelerate,
        switchOutCurve: AppMotion.accelerate,
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: isFavorite
            ? Icon(
                Icons.star_rounded,
                key: const ValueKey('favorite_active'),
                size: 23,
                color: scheme.tertiary,
              )
            : Icon(
                LucideIcons.star,
                key: const ValueKey('favorite_inactive'),
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
      ),
    );
  }
}

class _SelectionCircle extends StatelessWidget {
  const _SelectionCircle({required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotion.durationOf(context, AppMotion.fast);

    return AnimatedContainer(
      duration: duration,
      curve: AppMotion.decelerate,
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected ? scheme.primary : Colors.transparent,
        border: Border.all(
          color: isSelected ? scheme.primary : scheme.outline,
          width: isSelected ? 0 : 1.8,
        ),
      ),
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: duration,
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: isSelected
            ? Icon(
                LucideIcons.check,
                key: const ValueKey('selected_check'),
                size: 15,
                color: scheme.onPrimary,
              )
            : const SizedBox.shrink(key: ValueKey('unselected_empty')),
      ),
    );
  }
}

class UserList extends StatelessWidget {
  final List<User>? users;
  final List<User>? preSelectedUsers;
  final void Function(User user, bool isSelected)? onItemTapped;
  final void Function(User user)? onFavoriteIconTapped;
  final String searchQuery;
  final bool groupByFavorite;
  final Widget? emptySearchAction;

  const UserList({
    super.key,
    this.users,
    this.preSelectedUsers,
    this.onItemTapped,
    this.onFavoriteIconTapped,
    this.searchQuery = '',
    this.groupByFavorite = true,
    this.emptySearchAction,
  });

  bool _isSelected(User user) {
    return preSelectedUsers?.contains(user) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final allUsers = users;

    if (allUsers == null || allUsers.isEmpty) {
      return AppEmptyState(
        icon: LucideIcons.users,
        title: l10n.empty_list(l10n.players),
      );
    }

    final query = searchQuery.trim().toLowerCase();
    final filtered = query.isEmpty
        ? allUsers
        : allUsers
            .where((u) => u.name.toLowerCase().contains(query))
            .toList();

    if (filtered.isEmpty) {
      return _EmptySearchView(
        message: l10n.no_search_results,
        action: emptySearchAction,
      );
    }

    final bottomPadding = MediaQuery.paddingOf(context).bottom + AppSpacing.lg;
    final showSearchFooter = emptySearchAction != null && query.isNotEmpty;

    if (!groupByFavorite) {
      final itemCount = filtered.length + (showSearchFooter ? 1 : 0);
      return ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          bottomPadding,
        ),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
        itemBuilder: (context, index) {
          if (index == filtered.length) {
            return Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Center(child: emptySearchAction!),
            );
          }
          final user = filtered[index];
          return PlayerTile(
            user: user,
            isTapped: _isSelected(user),
            onItemTapped: onItemTapped,
            onFavoriteIconTapped: onFavoriteIconTapped,
          );
        },
      );
    }

    final favorites = filtered.where((u) => u.favorite || u.isOwner).toList();
    final others = filtered.where((u) => !u.favorite && !u.isOwner).toList();

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            bottomPadding,
          ),
          sliver: SliverMainAxisGroup(
            slivers: [
              if (favorites.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _SectionLabel(
                    title: l10n.favorites,
                    count: favorites.length,
                  ),
                ),
                SliverList.separated(
                  itemCount: favorites.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final user = favorites[index];
                    return PlayerTile(
                      user: user,
                      isTapped: _isSelected(user),
                      onItemTapped: onItemTapped,
                      onFavoriteIconTapped: onFavoriteIconTapped,
                    );
                  },
                ),
                if (others.isNotEmpty)
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.md),
                  ),
              ],
              if (others.isNotEmpty)
                SliverToBoxAdapter(
                  child: _OtherPlayersSection(
                    expansionKey: ValueKey('other_players_${query.isNotEmpty}'),
                    initiallyExpanded: query.isNotEmpty || favorites.isEmpty,
                    title: '${l10n.other_players} (${others.length})',
                    users: others,
                    isSelectedBuilder: _isSelected,
                    onItemTapped: onItemTapped,
                    onFavoriteIconTapped: onFavoriteIconTapped,
                  ),
                ),
              if (showSearchFooter)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: Center(child: emptySearchAction!),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.title,
    required this.count,
  });

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxs,
        AppSpacing.xs,
        AppSpacing.xxs,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            '$count',
            style: textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ).tabular,
          ),
        ],
      ),
    );
  }
}

class _OtherPlayersSection extends StatelessWidget {
  const _OtherPlayersSection({
    required this.expansionKey,
    required this.initiallyExpanded,
    required this.title,
    required this.users,
    required this.isSelectedBuilder,
    this.onItemTapped,
    this.onFavoriteIconTapped,
  });

  final Key expansionKey;
  final bool initiallyExpanded;
  final String title;
  final List<User> users;
  final bool Function(User user) isSelectedBuilder;
  final void Function(User user, bool isSelected)? onItemTapped;
  final void Function(User user)? onFavoriteIconTapped;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ExpansionTile(
      key: expansionKey,
      initiallyExpanded: initiallyExpanded,
      visualDensity: VisualDensity.standard,
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
      childrenPadding: const EdgeInsets.only(top: AppSpacing.xs),
      iconColor: scheme.onSurfaceVariant,
      collapsedIconColor: scheme.onSurfaceVariant,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.labelLarge?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      children: [
        for (int i = 0; i < users.length; i++)
          Padding(
            padding: EdgeInsets.only(
              bottom: i == users.length - 1 ? 0 : AppSpacing.xs,
            ),
            child: PlayerTile(
              user: users[i],
              isTapped: isSelectedBuilder(users[i]),
              onItemTapped: onItemTapped,
              onFavoriteIconTapped: onFavoriteIconTapped,
            ),
          ),
      ],
    );
  }
}

class _EmptySearchView extends StatelessWidget {
  const _EmptySearchView({
    required this.message,
    this.action,
  });

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.searchX,
                  size: 26,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                message,
                style: textTheme.titleMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (action != null) ...[
                const SizedBox(height: AppSpacing.md),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
