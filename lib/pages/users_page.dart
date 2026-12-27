import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/fragments/user_list.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/user.dart';
import 'package:anotador/pages/add_user_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class UsersScreen extends StatefulWidget {
  static const String routeName = '/users';
  final bool embedded;

  const UsersScreen({super.key, this.embedded = false});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  late final TextEditingController _searchController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    context.read<UserController>().refreshPlayerList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openAddPlayer() {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AddUserScreen(),
      ),
    );
  }

  void _openEditPlayer(User user) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddUserScreen(user: user),
      ),
    );
  }

  void _toggleFavorite(User user) {
    HapticFeedback.selectionClick();
    user.favorite = !user.favorite;
    context.read<UserController>().editPlayer(user);
  }

  void _clearSearch() {
    HapticFeedback.selectionClick();
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              leading: IconButton(
                icon: const Icon(LucideIcons.arrowLeft),
                tooltip: l10n.back,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              title: Text(l10n.players),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: IconButton.filledTonal(
                    icon: const Icon(LucideIcons.userPlus, size: 20),
                    tooltip: l10n.add_player,
                    onPressed: _openAddPlayer,
                  ),
                ),
              ],
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.embedded)
            _EmbeddedPlayersHeader(
              title: l10n.players,
              addTooltip: l10n.add_player,
              onAdd: _openAddPlayer,
            ),
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: _PlayersSearchField(
              controller: _searchController,
              query: _searchQuery,
              hintText: l10n.search_players,
              clearTooltip: l10n.cancel,
              onChanged: (value) => setState(() => _searchQuery = value),
              onClear: _clearSearch,
            ),
          ),
          Expanded(
            child: Consumer<UserController>(
              builder: (context, userController, _) {
                final players = userController.players;
                final Widget content;

                if (players == null) {
                  content = const AppSkeletonCardList(
                    key: ValueKey('players_loading'),
                    itemCount: 6,
                    itemHeight: 72,
                    showLeadingCircle: true,
                  );
                } else if (players.isEmpty) {
                  content = AppEmptyState(
                    key: const ValueKey('players_empty'),
                    icon: LucideIcons.users,
                    title: l10n.empty_list(l10n.players),
                    actionLabel: l10n.add_player,
                    actionIcon: LucideIcons.userPlus,
                    onAction: _openAddPlayer,
                  );
                } else {
                  content = RefreshIndicator.adaptive(
                    key: const ValueKey('players_populated'),
                    onRefresh: userController.refreshPlayerList,
                    child: UserList(
                      users: players,
                      searchQuery: _searchQuery,
                      onItemTapped: (user, _) => _openEditPlayer(user),
                      onFavoriteIconTapped: _toggleFavorite,
                    ),
                  );
                }

                return AnimatedSwitcher(
                  duration: AppMotion.durationOf(context, AppMotion.medium),
                  switchInCurve: AppMotion.decelerate,
                  switchOutCurve: AppMotion.accelerate,
                  child: content,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EmbeddedPlayersHeader extends StatelessWidget {
  const _EmbeddedPlayersHeader({
    required this.title,
    required this.addTooltip,
    required this.onAdd,
  });

  final String title;
  final String addTooltip;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.headlineLarge,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton.filledTonal(
              icon: const Icon(LucideIcons.userPlus, size: 20),
              tooltip: addTooltip,
              onPressed: onAdd,
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayersSearchField extends StatelessWidget {
  const _PlayersSearchField({
    required this.controller,
    required this.query,
    required this.hintText,
    required this.clearTooltip,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String query;
  final String hintText;
  final String clearTooltip;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;

    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor:
            isDark ? scheme.surfaceContainer : scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.xs),
          child: Icon(
            LucideIcons.search,
            size: 18,
            color: scheme.onSurfaceVariant,
          ),
        ),
        suffixIcon: AnimatedSwitcher(
          duration: AppMotion.durationOf(context, AppMotion.fast),
          child: query.isEmpty
              ? const SizedBox.shrink(key: ValueKey('search_empty'))
              : IconButton(
                  key: const ValueKey('search_clear'),
                  icon: Icon(
                    LucideIcons.x,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                  tooltip: clearTooltip,
                  onPressed: onClear,
                ),
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.chip,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.chip,
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.chip,
          borderSide: BorderSide(
            color: scheme.primary,
            width: 1.6,
          ),
        ),
      ),
    );
  }
}
