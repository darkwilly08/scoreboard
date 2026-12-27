import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/fragments/user_list.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/user.dart';
import 'package:anotador/widgets/dialogs/quick_add_player_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class PickPlayersScreen extends StatefulWidget {
  final void Function(List<User>)? onConfirmSelection;
  final List<User>? unavailableUsers;
  final List<User>? preSelectedUsers;
  final bool multipleSelection;

  const PickPlayersScreen({
    super.key,
    required this.onConfirmSelection,
    this.unavailableUsers,
    this.preSelectedUsers,
    this.multipleSelection = true,
  });

  @override
  State<PickPlayersScreen> createState() => _PickPlayersScreenState();
}

class _PickPlayersScreenState extends State<PickPlayersScreen> {
  late final TextEditingController _searchController;
  late final List<User> _selectedUsers;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _selectedUsers = List<User>.from(widget.preSelectedUsers ?? const []);
    context.read<UserController>().refreshPlayerList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onPlayerTapped(User user, bool isSelected) {
    setState(() {
      if (isSelected) {
        if (!widget.multipleSelection) {
          _selectedUsers
            ..clear()
            ..add(user);
        } else if (!_selectedUsers.contains(user)) {
          _selectedUsers.add(user);
        }
      } else {
        _selectedUsers.remove(user);
      }
    });
  }

  void _removeSelected(User user) {
    HapticFeedback.selectionClick();
    setState(() => _selectedUsers.remove(user));
  }

  void _clearSearch() {
    HapticFeedback.selectionClick();
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  Future<void> _openQuickAdd({String? initialName}) async {
    final created = await QuickAddPlayerSheet.show(
      context,
      initialName: initialName,
    );
    if (created == null || !mounted) return;

    HapticFeedback.lightImpact();
    setState(() {
      if (!widget.multipleSelection) {
        _selectedUsers
          ..clear()
          ..add(created);
      } else if (!_selectedUsers.contains(created)) {
        _selectedUsers.add(created);
      }
      if (_searchQuery.isNotEmpty) {
        _searchController.clear();
        _searchQuery = '';
      }
    });
  }

  void _confirmSelection() {
    HapticFeedback.lightImpact();
    widget.onConfirmSelection?.call(List<User>.from(_selectedUsers));
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final trimmedQuery = _searchQuery.trim();
    final acceptLabel = _selectedUsers.isNotEmpty
        ? '${l10n.accept} (${_selectedUsers.length})'
        : l10n.accept;

    return Scaffold(
      appBar: AppBar(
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
              tooltip: l10n.quick_add_player,
              onPressed: () => _openQuickAdd(
                initialName: trimmedQuery.isNotEmpty ? trimmedQuery : null,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: _PickerSearchField(
              controller: _searchController,
              query: _searchQuery,
              hintText: l10n.search_players,
              clearTooltip: l10n.cancel,
              onChanged: (value) => setState(() => _searchQuery = value),
              onClear: _clearSearch,
            ),
          ),
          _SelectedPlayersStrip(
            selectedUsers: _selectedUsers,
            onRemove: _removeSelected,
          ),
          Expanded(
            child: Consumer<UserController>(
              builder: (context, userController, _) {
                final players = userController.players;
                final Widget content;

                if (players == null) {
                  content = const AppSkeletonCardList(
                    key: ValueKey('picker_loading'),
                    itemCount: 6,
                    itemHeight: 72,
                    showLeadingCircle: true,
                  );
                } else {
                  final unavailable = widget.unavailableUsers ?? const <User>[];
                  final availableUsers =
                      players.where((u) => !unavailable.contains(u)).toList();

                  final hasExactMatch = trimmedQuery.isNotEmpty &&
                      availableUsers.any(
                        (u) =>
                            u.name.trim().toLowerCase() ==
                            trimmedQuery.toLowerCase(),
                      );

                  final Widget? emptySearchAction =
                      trimmedQuery.isNotEmpty && !hasExactMatch
                          ? FilledButton.tonalIcon(
                              onPressed: () =>
                                  _openQuickAdd(initialName: trimmedQuery),
                              icon: const Icon(LucideIcons.userPlus, size: 18),
                              label: Text(l10n.add_as_guest(trimmedQuery)),
                            )
                          : null;

                  content = MediaQuery.removePadding(
                    key: const ValueKey('picker_populated'),
                    context: context,
                    removeBottom: true,
                    child: UserList(
                      users: availableUsers,
                      preSelectedUsers: _selectedUsers,
                      searchQuery: _searchQuery,
                      onItemTapped: _onPlayerTapped,
                      emptySearchAction: emptySearchAction,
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
          _PickerBottomBar(
            cancelLabel: l10n.cancel,
            acceptLabel: acceptLabel,
            onCancel: () => Navigator.of(context).pop(),
            onAccept: _confirmSelection,
          ),
        ],
      ),
    );
  }
}

class _PickerSearchField extends StatelessWidget {
  const _PickerSearchField({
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
              ? const SizedBox.shrink(key: ValueKey('picker_search_empty'))
              : IconButton(
                  key: const ValueKey('picker_search_clear'),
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

class _SelectedPlayersStrip extends StatelessWidget {
  const _SelectedPlayersStrip({
    required this.selectedUsers,
    required this.onRemove,
  });

  final List<User> selectedUsers;
  final ValueChanged<User> onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotion.durationOf(context, AppMotion.medium);

    return AnimatedSize(
      duration: duration,
      curve: AppMotion.emphasized,
      alignment: Alignment.topCenter,
      child: selectedUsers.isEmpty
          ? const SizedBox.shrink()
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  for (int i = 0; i < selectedUsers.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.xs),
                    InputChip(
                      key: ValueKey(
                        'selected_chip_${selectedUsers[i].id ?? selectedUsers[i].name}',
                      ),
                      avatar: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.15,
                        child: AppAvatar(
                          initial: selectedUsers[i].initial,
                          seedText: selectedUsers[i].name,
                          size: 20,
                          isHighlighted: selectedUsers[i].isOwner,
                        ),
                      ),
                      label: Text(selectedUsers[i].name),
                      deleteIcon: Icon(
                        LucideIcons.x,
                        size: 15,
                        color: scheme.onPrimaryContainer,
                      ),
                      backgroundColor:
                          scheme.primaryContainer.withValues(alpha: 0.7),
                      side: BorderSide(
                        color: scheme.primary.withValues(alpha: 0.35),
                      ),
                      labelStyle:
                          Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: scheme.onPrimaryContainer,
                              ),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onDeleted: () => onRemove(selectedUsers[i]),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _PickerBottomBar extends StatelessWidget {
  const _PickerBottomBar({
    required this.cancelLabel,
    required this.acceptLabel,
    required this.onCancel,
    required this.onAccept,
  });

  final String cancelLabel;
  final String acceptLabel;
  final VoidCallback onCancel;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCancel,
                  child: Text(
                    cancelLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  onPressed: onAccept,
                  child: Text(
                    acceptLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
