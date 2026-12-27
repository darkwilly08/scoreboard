import 'dart:math' as math;

import 'package:anotador/constants/const_variables.dart';
import 'package:anotador/controllers/owner_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/widgets/snackbars.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class OnBoardingPage extends StatefulWidget {
  static const String routeName = '/onboarding';

  const OnBoardingPage({super.key});

  @override
  State<OnBoardingPage> createState() => _OnBoardingPageState();
}

class _OnBoardingPageState extends State<OnBoardingPage> {
  static const int _totalSteps = 2;

  late final PageController _pageController;
  late final TextEditingController _nameController;
  late final FocusNode _nameFocusNode;

  int _currentPage = 0;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _nameController = TextEditingController();
    _nameFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    if (page == _currentPage) return;
    HapticFeedback.selectionClick();
    if (page == 0) {
      FocusScope.of(context).unfocus();
    }
    final duration = AppMotion.durationOf(context, AppMotion.standard);
    if (duration == Duration.zero) {
      _pageController.jumpToPage(page);
    } else {
      _pageController.animateToPage(
        page,
        duration: duration,
        curve: AppMotion.emphasized,
      );
    }
  }

  Future<void> _submitName() async {
    if (_isSaving) return;
    final l10n = AppLocalizations.of(context)!;
    final trimmed = _nameController.text.trim();

    if (trimmed.isEmpty) {
      HapticFeedback.heavyImpact();
      showErrorSnackBar(context, l10n.onboarding_missing_name);
      _nameFocusNode.requestFocus();
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _isSaving = true);

    try {
      await context.read<OwnerController>().createOwner(trimmed);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafeArea = MediaQuery.paddingOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final isKeyboardOpen = keyboardInset > 0;
    final availableHeight = screenHeight - keyboardInset;

    return Scaffold(
      backgroundColor: scheme.surface,
      resizeToAvoidBottomInset: false,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Padding(
          padding: EdgeInsets.only(bottom: keyboardInset),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    _OnboardingHeader(
                      currentStep: _currentPage,
                      totalSteps: _totalSteps,
                    ),
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        physics: _isSaving
                            ? const NeverScrollableScrollPhysics()
                            : const BouncingScrollPhysics(),
                        onPageChanged: (index) {
                          if (index == 0) {
                            FocusScope.of(context).unfocus();
                          }
                          setState(() => _currentPage = index);
                        },
                        children: [
                          const _OnboardingWelcomeStep(),
                          _OnboardingProfileStep(
                            controller: _nameController,
                            focusNode: _nameFocusNode,
                            isSaving: _isSaving,
                            isKeyboardOpen: isKeyboardOpen,
                            availableHeight: availableHeight,
                            onSubmitted: _submitName,
                          ),
                        ],
                      ),
                    ),
                    _OnboardingBottomBar(
                      currentStep: _currentPage,
                      isSaving: _isSaving,
                      bottomPadding: isKeyboardOpen
                          ? AppSpacing.sm
                          : math.max(bottomSafeArea, AppSpacing.md),
                      onNext: () => _goToPage(1),
                      onBack: () => _goToPage(0),
                      onDone: _submitName,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingHeader extends StatelessWidget {
  const _OnboardingHeader({
    required this.currentStep,
    required this.totalSteps,
  });

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotion.durationOf(context, AppMotion.medium);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Semantics(
        label: '${currentStep + 1} / $totalSteps',
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List<Widget>.generate(totalSteps, (index) {
            final isActive = index == currentStep;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
              child: AnimatedContainer(
                duration: duration,
                curve: AppMotion.emphasized,
                width: isActive ? 28 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isActive ? scheme.primary : scheme.outlineVariant,
                  borderRadius: AppRadius.chip,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _OnboardingIllustrationFrame extends StatelessWidget {
  const _OnboardingIllustrationFrame({
    required this.assetPath,
    required this.maxHeight,
    required this.padding,
  });

  final String assetPath;
  final double maxHeight;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.5 : 0.7),
          width: 1,
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Image.asset(
          assetPath,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

class _OnboardingWelcomeStep extends StatelessWidget {
  const _OnboardingWelcomeStep();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _OnboardingIllustrationFrame(
            assetPath: AssetsConstants.onboardingWelcome,
            maxHeight: 230,
            padding: EdgeInsets.all(AppSpacing.lg),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            l10n.onboarding_welcome_title,
            style: textTheme.headlineLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.onboarding_welcome_description,
            style: textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 3,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: AppRadius.chip,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.onboarding_quote,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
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

class _OnboardingProfileStep extends StatelessWidget {
  const _OnboardingProfileStep({
    required this.controller,
    required this.focusNode,
    required this.isSaving,
    required this.isKeyboardOpen,
    required this.availableHeight,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isSaving;
  final bool isKeyboardOpen;
  final double availableHeight;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final duration = AppMotion.durationOf(context, AppMotion.medium);

    final hideIllustration = isKeyboardOpen && availableHeight < 460;
    final illustrationHeight = isKeyboardOpen ? 104.0 : 210.0;
    final illustrationPadding = EdgeInsets.all(
      isKeyboardOpen ? AppSpacing.sm : AppSpacing.lg,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSize(
            duration: duration,
            curve: AppMotion.emphasized,
            alignment: Alignment.topCenter,
            child: hideIllustration
                ? const SizedBox.shrink()
                : Padding(
                    padding: EdgeInsets.only(
                      bottom: isKeyboardOpen ? AppSpacing.md : AppSpacing.xl,
                    ),
                    child: _OnboardingIllustrationFrame(
                      assetPath: AssetsConstants.onboardingDisplayname,
                      maxHeight: illustrationHeight,
                      padding: illustrationPadding,
                    ),
                  ),
          ),
          Text(
            l10n.onboarding_letsgo_title,
            style: textTheme.headlineLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.onboarding_letsgo_description,
            style: textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: controller,
            focusNode: focusNode,
            enabled: !isSaving,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.givenName],
            onFieldSubmitted: (_) => onSubmitted(),
            decoration: InputDecoration(
              labelText: l10n.display_name,
              hintText: l10n.display_name,
              prefixIcon: Icon(
                LucideIcons.user,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingBottomBar extends StatelessWidget {
  const _OnboardingBottomBar({
    required this.currentStep,
    required this.isSaving,
    required this.bottomPadding,
    required this.onNext,
    required this.onBack,
    required this.onDone,
  });

  final int currentStep;
  final bool isSaving;
  final double bottomPadding;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotion.durationOf(context, AppMotion.medium);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        bottomPadding,
      ),
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: AppMotion.decelerate,
        switchOutCurve: AppMotion.accelerate,
        child: currentStep == 0
            ? SizedBox(
                key: const ValueKey<String>('step-0-cta'),
                width: double.infinity,
                child: FilledButton(
                  onPressed: onNext,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          l10n.start,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(LucideIcons.arrowRight, size: 18),
                    ],
                  ),
                ),
              )
            : Row(
                key: const ValueKey<String>('step-1-cta'),
                children: [
                  IconButton.outlined(
                    onPressed: isSaving ? null : onBack,
                    tooltip: l10n.back,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(52, 52),
                      side: BorderSide(
                        color: scheme.outlineVariant,
                        width: 1.2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    icon: const Icon(LucideIcons.arrowLeft, size: 20),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: isSaving ? null : onDone,
                      child: isSaving
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: scheme.onPrimary,
                              ),
                            )
                          : Text(
                              l10n.done,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
