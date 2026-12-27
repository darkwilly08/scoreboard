import 'package:flutter/material.dart';

/// 8dp-rhythm spacing scale used across all screens.
class AppSpacing {
  AppSpacing._();

  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;

  static const EdgeInsets screenHorizontal =
      EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets cardPadding = EdgeInsets.all(md);
}

/// Consistent border radius tokens for M3 surfaces and controls.
class AppRadius {
  AppRadius._();

  static const double sm = 10.0;
  static const double md = 14.0;
  static const double lg = 18.0;
  static const double xl = 24.0;
  static const double pill = 999.0;

  static final BorderRadius card = BorderRadius.circular(lg);
  static final BorderRadius input = BorderRadius.circular(md);
  static final BorderRadius chip = BorderRadius.circular(pill);
  static final BorderRadius sheetTop =
      const BorderRadius.vertical(top: Radius.circular(28.0));
}

/// Motion duration and easing tokens.
class AppMotion {
  AppMotion._();

  static const Duration fast = Duration(milliseconds: 120);
  static const Duration medium = Duration(milliseconds: 240);
  static const Duration standard = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 420);

  static const Curve emphasized = Curves.easeInOutCubicEmphasized;
  static const Curve decelerate = Curves.easeOutCubic;
  static const Curve accelerate = Curves.easeInCubic;

  /// Returns [Duration.zero] when OS reduced-motion is enabled.
  static Duration durationOf(BuildContext context, Duration normal) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : normal;
  }
}

/// Helper extension for tabular numeric styles (scores, dates, stats).
extension AppTextStyleX on TextStyle {
  TextStyle get tabular => copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
