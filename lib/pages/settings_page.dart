import 'package:anotador/backup_and_restore/backup_and_restore.dart';
import 'package:anotador/backup_and_restore/models/backup.dart';
import 'package:anotador/backup_and_restore/models/backup_type.dart';
import 'package:anotador/constants/const_variables.dart';
import 'package:anotador/controllers/locale_controller.dart';
import 'package:anotador/controllers/settings_controller.dart';
import 'package:anotador/controllers/theme_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/main.dart';
import 'package:anotador/model/custom_locale.dart';
import 'package:anotador/utils/app_data.dart';
import 'package:anotador/utils/localization_helper.dart';
import 'package:anotador/widgets/snackbars.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatefulWidget {
  static const String routeName = '/settings';

  final bool embedded;

  const SettingsScreen({super.key, this.embedded = false});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _resolveAppVersion() {
    try {
      final version = AppData.packageInfo.version;
      return version.isNotEmpty ? version : '—';
    } catch (_) {
      return '—';
    }
  }

  Future<void> _selectLanguage(CustomLocale currentLocale) async {
    final l10n = AppLocalizations.of(context)!;
    final localizationHelper = LocalizationHelper.of(context);

    final chosen = await showAppChoiceSheet<CustomLocale>(
      context: context,
      title: l10n.languageSelector,
      items: AppConstants.languages,
      selected: currentLocale,
      labelBuilder: (item) => localizationHelper.get(item.languageCode),
    );

    if (chosen == null || !mounted) return;
    await context.read<LocaleController>().changeLanguage(chosen.languageCode);
  }

  Future<void> _handleBackup() async {
    final l10n = AppLocalizations.of(context)!;
    final localizationHelper = LocalizationHelper.of(context);

    final options = AppConstants.backupOptions.entries
        .map((e) => Backup(e.key, localizationHelper.get(e.value)))
        .toList(growable: false);

    final selected = await showAppChoiceSheet<Backup>(
      context: context,
      title: l10n.backup_options_title,
      items: options,
      selected: null,
      labelBuilder: (item) => item.name,
    );

    if (selected == null || !mounted) return;

    if (selected.type == BackupType.googleDrive) {
      showSuccessSnackBar(context, l10n.comingSoon);
      return;
    }

    try {
      final backup = await BackupAndRestore.instance.backup(selected.type);
      if (!mounted) return;

      if (backup.result == null) {
        final shouldOpenSettings = await showAppConfirmDialog(
          context: context,
          title: l10n.access_denied,
          message: l10n.access_denied_description,
        );
        if (shouldOpenSettings == true) {
          await openAppSettings();
        }
        return;
      }

      showSuccessSnackBar(
        context,
        l10n.backup_success,
        duration: const Duration(seconds: 5),
      );
    } catch (_) {
      if (!mounted) return;
      showErrorSnackBar(context, l10n.restore_error_general);
    }
  }

  Future<void> _handleRestore() async {
    final l10n = AppLocalizations.of(context)!;

    try {
      await BackupAndRestore.instance.restore();
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(l10n.restore_success),
            content: Text(l10n.restore_success_message),
            actions: [
              FilledButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  RestartWidget.restartApp(dialogContext);
                },
                child: Text(l10n.reload),
              ),
            ],
          ),
        ),
      );
    } on ArgumentError {
      if (!mounted) return;
      showErrorSnackBar(context, l10n.restore_error_invalid_file);
    } catch (_) {
      if (!mounted) return;
      showErrorSnackBar(context, l10n.restore_error_general);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bottomClearance = MediaQuery.paddingOf(context).bottom + AppSpacing.lg;
    final version = _resolveAppVersion();

    return Scaffold(
      body: CustomScrollView(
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
            title: Text(l10n.settings),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              bottomClearance,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(
                [
                  AppSectionHeader(title: l10n.interface),
                  AppSurfaceGroup(
                    children: [
                      const _ThemeModeRow(),
                      _LanguageSettingsRow(onTap: _selectLanguage),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppSectionHeader(title: l10n.quick_score_section),
                  const AppSurfaceGroup(
                    children: [
                      _QuickScoreGestureRow(),
                      _ShowRoundDeltasRow(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppSectionHeader(title: l10n.backup),
                  AppSurfaceGroup(
                    children: [
                      AppSettingsRow(
                        icon: LucideIcons.download,
                        title: l10n.backup,
                        value: l10n.manual,
                        onTap: _handleBackup,
                      ),
                      AppSettingsRow(
                        icon: LucideIcons.upload,
                        title: l10n.restore,
                        subtitle: l10n.pick_backup_file,
                        onTap: _handleRestore,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _AppVersionFooter(
                    label: '${l10n.title} · ${l10n.version} $version',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeModeRow extends StatelessWidget {
  const _ThemeModeRow();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDarkMode = context.select<ThemeController, bool>(
      (controller) => controller.isDarkMode,
    );

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isDarkMode ? LucideIcons.moon : LucideIcons.sun,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  l10n.theme,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            style: const ButtonStyle(
              minimumSize: WidgetStatePropertyAll(Size(48, 48)),
              padding: WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              ),
            ),
            segments: [
              ButtonSegment<bool>(
                value: false,
                icon: const Icon(LucideIcons.sun, size: 16),
                label: Text(
                  l10n.light_theme,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ButtonSegment<bool>(
                value: true,
                icon: const Icon(LucideIcons.moon, size: 16),
                label: Text(
                  l10n.dark_theme,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            selected: {isDarkMode},
            onSelectionChanged: (selection) {
              if (selection.isEmpty) return;
              HapticFeedback.selectionClick();
              context.read<ThemeController>().changeMode(selection.first);
            },
          ),
        ],
      ),
    );
  }
}

class _LanguageSettingsRow extends StatelessWidget {
  const _LanguageSettingsRow({required this.onTap});

  final Future<void> Function(CustomLocale currentLocale) onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currentLocale = context.select<LocaleController, CustomLocale>(
      (controller) => controller.customLocale,
    );
    final currentLabel =
        LocalizationHelper.of(context).get(currentLocale.languageCode);

    return AppSettingsRow(
      icon: LucideIcons.globe,
      title: l10n.language,
      value: currentLabel,
      onTap: () => onTap(currentLocale),
    );
  }
}

class _QuickScoreGestureRow extends StatelessWidget {
  const _QuickScoreGestureRow();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final requireLongPress = context.select<SettingsController, bool>(
      (controller) => controller.requireLongPressForQuickScore,
    );

    return AppSwitchRow(
      icon: LucideIcons.hand,
      title: l10n.require_long_press_title,
      subtitle: requireLongPress
          ? l10n.require_long_press_subtitle_on
          : l10n.require_long_press_subtitle_off,
      value: requireLongPress,
      onChanged: (value) {
        context.read<SettingsController>().setRequireLongPressForQuickScore(
              value,
            );
      },
    );
  }
}

class _ShowRoundDeltasRow extends StatelessWidget {
  const _ShowRoundDeltasRow();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final showRoundDeltas = context.select<SettingsController, bool>(
      (controller) => controller.showRoundDeltas,
    );

    return AppSwitchRow(
      icon: LucideIcons.diff,
      title: l10n.show_round_deltas_title,
      subtitle: l10n.show_round_deltas_subtitle,
      value: showRoundDeltas,
      onChanged: (value) {
        context.read<SettingsController>().setShowRoundDeltas(value);
      },
    );
  }
}

class _AppVersionFooter extends StatelessWidget {
  const _AppVersionFooter({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ).tabular,
      ),
    );
  }
}
