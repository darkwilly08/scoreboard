import 'dart:math' as math;

import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class QuickAddPlayerSheet extends StatefulWidget {
  final String? initialName;

  const QuickAddPlayerSheet({super.key, this.initialName});

  static Future<User?> show(
    BuildContext context, {
    String? initialName,
  }) {
    return showAppBottomSheet<User>(
      context: context,
      builder: (_) => QuickAddPlayerSheet(initialName: initialName),
    );
  }

  @override
  State<QuickAddPlayerSheet> createState() => _QuickAddPlayerSheetState();
}

class _QuickAddPlayerSheetState extends State<QuickAddPlayerSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  bool _isGuest = true;
  bool _isFavorite = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialName?.trim() ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      HapticFeedback.heavyImpact();
      return;
    }

    final trimmed = _nameController.text.trim();
    setState(() => _isSaving = true);
    HapticFeedback.lightImpact();

    try {
      final userController = context.read<UserController>();
      final User created;
      if (_isGuest) {
        created = await userController.findOrCreateGuest(trimmed);
      } else {
        created = await userController.addPlayer(
          User(
            name: trimmed,
            initial: trimmed[0].toUpperCase(),
            favorite: _isFavorite,
          ),
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop<User>(created);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = math.max(
      MediaQuery.viewInsetsOf(context).bottom,
      MediaQuery.paddingOf(context).bottom,
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        bottomInset + AppSpacing.lg,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _nameController,
                  builder: (context, value, _) {
                    final trimmedName = value.text.trim();
                    return AppAvatar(
                      size: 40,
                      initial: trimmedName,
                      seedText: trimmedName.isEmpty ? null : trimmedName,
                    );
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.quick_add_player,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.headlineSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _save(),
              decoration: InputDecoration(
                labelText: l10n.input_name,
                hintText: l10n.quick_player_name_hint,
                prefixIcon: const Icon(LucideIcons.user, size: 18),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n.error_field_mandatory;
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AnimatedSize(
              duration: AppMotion.durationOf(context, AppMotion.medium),
              curve: AppMotion.emphasized,
              alignment: Alignment.topCenter,
              child: AppSurfaceGroup(
                children: [
                  AppSwitchRow(
                    icon: LucideIcons.clock,
                    title: l10n.guest_only_this_match,
                    value: _isGuest,
                    onChanged: (value) => setState(() => _isGuest = value),
                  ),
                  if (!_isGuest)
                    AppSwitchRow(
                      icon: LucideIcons.star,
                      title: l10n.favorite,
                      value: _isFavorite,
                      onChanged: (value) =>
                          setState(() => _isFavorite = value),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _isSaving ? null : () => Navigator.of(context).pop(),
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
                    onPressed: _isSaving ? null : _save,
                    child: Text(
                      l10n.save,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
