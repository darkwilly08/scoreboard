import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/user.dart';
import 'package:anotador/widgets/snackbars.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class AddUserScreen extends StatefulWidget {
  final User? user;

  const AddUserScreen({super.key, this.user});

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _initialController;
  late bool _isFavorite;
  late bool _initialManuallyEdited;
  bool _isSaving = false;

  bool get _isEditMode => widget.user != null;
  bool get _canDelete => _isEditMode && widget.user?.isOwner != true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user?.name ?? '');
    _initialController =
        TextEditingController(text: widget.user?.initial ?? '');
    _isFavorite = widget.user?.favorite ?? false;
    _initialManuallyEdited = _isEditMode;

    _nameController.addListener(_syncAutoInitial);
  }

  @override
  void dispose() {
    _nameController
      ..removeListener(_syncAutoInitial)
      ..dispose();
    _initialController.dispose();
    super.dispose();
  }

  void _syncAutoInitial() {
    if (_isEditMode || _initialManuallyEdited) return;
    final trimmed = _nameController.text.trim();
    final autoInitial = trimmed.isNotEmpty ? trimmed[0].toUpperCase() : '';
    if (_initialController.text != autoInitial) {
      _initialController.value = TextEditingValue(
        text: autoInitial,
        selection: TextSelection.collapsed(offset: autoInitial.length),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final targetUser = widget.user;
    if (targetUser == null || targetUser.isOwner) return;

    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: l10n.are_you_sure,
      message: targetUser.name,
      isDestructive: true,
    );

    if (confirmed != true || !mounted) return;

    final id = targetUser.id;
    final name = targetUser.name;
    if (id != null) {
      await context.read<UserController>().deletePlayerById(id);
    }

    if (!mounted) return;
    Navigator.of(context).pop();
    showSuccessSnackBar(context, l10n.player_removed_success(name));
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      HapticFeedback.heavyImpact();
      return;
    }

    setState(() => _isSaving = true);
    HapticFeedback.lightImpact();

    final l10n = AppLocalizations.of(context)!;
    final userController = context.read<UserController>();
    final trimmedName = _nameController.text.trim();
    final trimmedInitial = _initialController.text.trim().toUpperCase();

    try {
      if (_isEditMode) {
        final existing = widget.user!;
        final updated = User(
          id: existing.id,
          name: trimmedName,
          initial: trimmedInitial,
          favorite: _isFavorite,
          isGuest: existing.isGuest,
          lastPlayedAt: existing.lastPlayedAt,
          matchCount: existing.matchCount,
        );
        await userController.editPlayer(updated);
        if (!mounted) return;
        Navigator.of(context).pop();
        showSuccessSnackBar(context, l10n.player_edited_success(trimmedName));
      } else {
        final created = User(
          name: trimmedName,
          initial: trimmedInitial,
          favorite: _isFavorite,
        );
        await userController.addPlayer(created);
        if (!mounted) return;
        Navigator.of(context).pop();
        showSuccessSnackBar(context, l10n.player_added_success(trimmedName));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          tooltip: l10n.back,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(_isEditMode ? l10n.edit_player : l10n.add_player),
        actions: [
          if (_canDelete)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: IconButton(
                icon: Icon(LucideIcons.trash2, color: scheme.error),
                tooltip: l10n.are_you_sure,
                onPressed: _isSaving ? null : _confirmDelete,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListenableBuilder(
                          listenable: Listenable.merge([
                            _nameController,
                            _initialController,
                          ]),
                          builder: (context, _) {
                            final previewName = _nameController.text.trim();
                            final previewInitial =
                                _initialController.text.trim().isNotEmpty
                                    ? _initialController.text.trim()
                                    : previewName;
                            return _AvatarPreviewHeader(
                              initial: previewInitial,
                              seedText:
                                  previewName.isEmpty ? null : previewName,
                              isOwner: widget.user?.isOwner == true,
                              ownerLabel: l10n.me_tag,
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        TextFormField(
                          controller: _nameController,
                          autofocus: !_isEditMode,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: l10n.input_name,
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
                        TextFormField(
                          controller: _initialController,
                          maxLength: 1,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.done,
                          inputFormatters: [
                            const _UpperCaseTextFormatter(),
                            LengthLimitingTextInputFormatter(1),
                          ],
                          onChanged: (value) {
                            _initialManuallyEdited = value.trim().isNotEmpty;
                          },
                          onFieldSubmitted: (_) => _save(),
                          decoration: InputDecoration(
                            labelText: l10n.input_initial,
                            counterText: '',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return l10n.error_field_mandatory;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppSurfaceGroup(
                          children: [
                            AppSwitchRow(
                              icon: LucideIcons.star,
                              title: l10n.favorite,
                              value: _isFavorite,
                              onChanged: (value) =>
                                  setState(() => _isFavorite = value),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          _StickyFormFooter(
            cancelLabel: l10n.cancel,
            saveLabel: l10n.save,
            isBusy: _isSaving,
            onCancel: () => Navigator.of(context).pop(),
            onSave: _save,
          ),
        ],
      ),
    );
  }
}

class _AvatarPreviewHeader extends StatelessWidget {
  const _AvatarPreviewHeader({
    required this.initial,
    required this.seedText,
    required this.isOwner,
    required this.ownerLabel,
  });

  final String initial;
  final String? seedText;
  final bool isOwner;
  final String ownerLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppAvatar(
          size: 72,
          initial: initial,
          seedText: seedText,
          isHighlighted: isOwner,
        ),
        if (isOwner) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: AppRadius.chip,
            ),
            child: Text(
              ownerLabel,
              style: textTheme.labelMedium?.copyWith(
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StickyFormFooter extends StatelessWidget {
  const _StickyFormFooter({
    required this.cancelLabel,
    required this.saveLabel,
    required this.isBusy,
    required this.onCancel,
    required this.onSave,
  });

  final String cancelLabel;
  final String saveLabel;
  final bool isBusy;
  final VoidCallback onCancel;
  final VoidCallback onSave;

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
                  onPressed: isBusy ? null : onCancel,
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
                  onPressed: isBusy ? null : onSave,
                  child: Text(
                    saveLabel,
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

class _UpperCaseTextFormatter extends TextInputFormatter {
  const _UpperCaseTextFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
