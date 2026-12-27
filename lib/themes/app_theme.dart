import 'package:anotador/constants/const_variables.dart';
import 'package:anotador/design_system/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 2026 Material 3 Design System theme for Scoreboard / Anotador.
///
/// Built around an editorial tabletop emerald + warm slate tonal surface
/// hierarchy with full light & dark mode parity and Android Predictive Back.
class AppTheme {
  AppTheme._();

  // Light palette tokens
  static const Color _lightPrimary = Color(0xFF0B7A5C);
  static const Color _lightOnPrimary = Color(0xFFFFFFFF);
  static const Color _lightPrimaryContainer = Color(0xFFD2F4E8);
  static const Color _lightOnPrimaryContainer = Color(0xFF04382A);

  static const Color _lightSecondary = Color(0xFF2B5B6C);
  static const Color _lightOnSecondary = Color(0xFFFFFFFF);
  static const Color _lightSecondaryContainer = Color(0xFFD8EBF2);
  static const Color _lightOnSecondaryContainer = Color(0xFF0E2C36);

  static const Color _lightTertiary = Color(0xFFC96A1B);
  static const Color _lightOnTertiary = Color(0xFFFFFFFF);
  static const Color _lightTertiaryContainer = Color(0xFFFFE6CF);
  static const Color _lightOnTertiaryContainer = Color(0xFF4A2200);

  static const Color _lightError = Color(0xFFC9372C);
  static const Color _lightOnError = Color(0xFFFFFFFF);
  static const Color _lightErrorContainer = Color(0xFFFDE2DF);
  static const Color _lightOnErrorContainer = Color(0xFF5C120D);

  static const Color _lightSurface = Color(0xFFF6F8F7);
  static const Color _lightOnSurface = Color(0xFF111614);
  static const Color _lightOnSurfaceVariant = Color(0xFF4E5954);
  static const Color _lightOutline = Color(0xFF838F89);
  static const Color _lightOutlineVariant = Color(0xFFD8DFDB);

  static const Color _lightSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color _lightSurfaceContainerLow = Color(0xFFEEF2F0);
  static const Color _lightSurfaceContainer = Color(0xFFE7ECE9);
  static const Color _lightSurfaceContainerHigh = Color(0xFFDFE5E2);
  static const Color _lightSurfaceContainerHighest = Color(0xFFD5DDD9);

  // Dark palette tokens
  static const Color _darkPrimary = Color(0xFF3ED6A4);
  static const Color _darkOnPrimary = Color(0xFF03261C);
  static const Color _darkPrimaryContainer = Color(0xFF0F4636);
  static const Color _darkOnPrimaryContainer = Color(0xFFB8F5DF);

  static const Color _darkSecondary = Color(0xFF8EC5D6);
  static const Color _darkOnSecondary = Color(0xFF092832);
  static const Color _darkSecondaryContainer = Color(0xFF1C3D49);
  static const Color _darkOnSecondaryContainer = Color(0xFFCBEAF4);

  static const Color _darkTertiary = Color(0xFFFFB36B);
  static const Color _darkOnTertiary = Color(0xFF421D00);
  static const Color _darkTertiaryContainer = Color(0xFF613008);
  static const Color _darkOnTertiaryContainer = Color(0xFFFFE2C7);

  static const Color _darkError = Color(0xFFFF7A70);
  static const Color _darkOnError = Color(0xFF4A0D09);
  static const Color _darkErrorContainer = Color(0xFF691913);
  static const Color _darkOnErrorContainer = Color(0xFFFFDAD6);

  static const Color _darkSurface = Color(0xFF0E1110);
  static const Color _darkOnSurface = Color(0xFFECF1EE);
  static const Color _darkOnSurfaceVariant = Color(0xFF9AA7A1);
  static const Color _darkOutline = Color(0xFF636E69);
  static const Color _darkOutlineVariant = Color(0xFF28302C);

  static const Color _darkSurfaceContainerLowest = Color(0xFF090B0A);
  static const Color _darkSurfaceContainerLow = Color(0xFF151A18);
  static const Color _darkSurfaceContainer = Color(0xFF1B211F);
  static const Color _darkSurfaceContainerHigh = Color(0xFF232A27);
  static const Color _darkSurfaceContainerHighest = Color(0xFF2D3531);

  static const ColorScheme lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: _lightPrimary,
    onPrimary: _lightOnPrimary,
    primaryContainer: _lightPrimaryContainer,
    onPrimaryContainer: _lightOnPrimaryContainer,
    secondary: _lightSecondary,
    onSecondary: _lightOnSecondary,
    secondaryContainer: _lightSecondaryContainer,
    onSecondaryContainer: _lightOnSecondaryContainer,
    tertiary: _lightTertiary,
    onTertiary: _lightOnTertiary,
    tertiaryContainer: _lightTertiaryContainer,
    onTertiaryContainer: _lightOnTertiaryContainer,
    error: _lightError,
    onError: _lightOnError,
    errorContainer: _lightErrorContainer,
    onErrorContainer: _lightOnErrorContainer,
    surface: _lightSurface,
    onSurface: _lightOnSurface,
    onSurfaceVariant: _lightOnSurfaceVariant,
    outline: _lightOutline,
    outlineVariant: _lightOutlineVariant,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF1F2623),
    onInverseSurface: Color(0xFFEFF4F1),
    inversePrimary: _darkPrimary,
    surfaceTint: _lightPrimary,
    surfaceContainerLowest: _lightSurfaceContainerLowest,
    surfaceContainerLow: _lightSurfaceContainerLow,
    surfaceContainer: _lightSurfaceContainer,
    surfaceContainerHigh: _lightSurfaceContainerHigh,
    surfaceContainerHighest: _lightSurfaceContainerHighest,
  );

  static const ColorScheme darkColorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: _darkPrimary,
    onPrimary: _darkOnPrimary,
    primaryContainer: _darkPrimaryContainer,
    onPrimaryContainer: _darkOnPrimaryContainer,
    secondary: _darkSecondary,
    onSecondary: _darkOnSecondary,
    secondaryContainer: _darkSecondaryContainer,
    onSecondaryContainer: _darkOnSecondaryContainer,
    tertiary: _darkTertiary,
    onTertiary: _darkOnTertiary,
    tertiaryContainer: _darkTertiaryContainer,
    onTertiaryContainer: _darkOnTertiaryContainer,
    error: _darkError,
    onError: _darkOnError,
    errorContainer: _darkErrorContainer,
    onErrorContainer: _darkOnErrorContainer,
    surface: _darkSurface,
    onSurface: _darkOnSurface,
    onSurfaceVariant: _darkOnSurfaceVariant,
    outline: _darkOutline,
    outlineVariant: _darkOutlineVariant,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFE5EBE8),
    onInverseSurface: Color(0xFF1A201D),
    inversePrimary: _lightPrimary,
    surfaceTint: _darkPrimary,
    surfaceContainerLowest: _darkSurfaceContainerLowest,
    surfaceContainerLow: _darkSurfaceContainerLow,
    surfaceContainer: _darkSurfaceContainer,
    surfaceContainerHigh: _darkSurfaceContainerHigh,
    surfaceContainerHighest: _darkSurfaceContainerHighest,
  );

  static TextTheme _buildTextTheme(ColorScheme scheme) {
    final base = scheme.brightness == Brightness.dark
        ? Typography.material2021().white
        : Typography.material2021().black;

    return base
        .apply(
          fontFamily: AppConstants.fontFamily,
          bodyColor: scheme.onSurface,
          displayColor: scheme.onSurface,
        )
        .copyWith(
          displayLarge: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 44,
            height: 1.1,
            fontWeight: FontWeight.w700,
            letterSpacing: -1.0,
            color: scheme.onSurface,
          ),
          displayMedium: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 34,
            height: 1.15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: scheme.onSurface,
          ),
          displaySmall: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 28,
            height: 1.18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: scheme.onSurface,
          ),
          headlineLarge: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 26,
            height: 1.2,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.35,
            color: scheme.onSurface,
          ),
          headlineMedium: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 22,
            height: 1.24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.25,
            color: scheme.onSurface,
          ),
          headlineSmall: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 19,
            height: 1.28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.15,
            color: scheme.onSurface,
          ),
          titleLarge: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 18,
            height: 1.3,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
            color: scheme.onSurface,
          ),
          titleMedium: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 16,
            height: 1.35,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
          titleSmall: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 14,
            height: 1.35,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
            color: scheme.onSurface,
          ),
          bodyLarge: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 16,
            height: 1.45,
            fontWeight: FontWeight.w400,
            color: scheme.onSurface,
          ),
          bodyMedium: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 14,
            height: 1.45,
            fontWeight: FontWeight.w400,
            color: scheme.onSurface,
          ),
          bodySmall: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 12,
            height: 1.4,
            fontWeight: FontWeight.w400,
            color: scheme.onSurfaceVariant,
          ),
          labelLarge: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 14,
            height: 1.25,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
            color: scheme.onSurface,
          ),
          labelMedium: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 12,
            height: 1.25,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
            color: scheme.onSurfaceVariant,
          ),
          labelSmall: TextStyle(
            fontFamily: AppConstants.fontFamily,
            fontSize: 11,
            height: 1.2,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: scheme.onSurfaceVariant,
          ),
        );
  }

  static ThemeData _buildTheme(ColorScheme scheme) {
    final textTheme = _buildTextTheme(scheme);
    final isDark = scheme.brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      fontFamily: AppConstants.fontFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surfaceContainerLow,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: scheme.onSurface),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: scheme.onPrimaryContainer, size: 22);
          }
          return IconThemeData(color: scheme.onSurfaceVariant, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return textTheme.labelSmall?.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w700,
            );
          }
          return textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w400,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: isDark
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainerLowest,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme:
            IconThemeData(color: scheme.onPrimaryContainer, size: 22),
        unselectedIconTheme:
            IconThemeData(color: scheme.onSurfaceVariant, size: 22),
        selectedLabelTextStyle: textTheme.labelSmall?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: textTheme.labelSmall?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w400,
        ),
      ),
      cardTheme: CardThemeData(
        color: isDark
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: isDark ? 0.5 : 0.7),
            width: 1,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          side: BorderSide(color: scheme.outlineVariant, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? scheme.surfaceContainer
            : scheme.surfaceContainerLow,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(
            color: scheme.primary,
            width: 1.8,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(
            color: scheme.error,
            width: 1.2,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(
            color: scheme.error,
            width: 1.8,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: scheme.outlineVariant),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return scheme.primaryContainer;
            }
            return isDark
                ? scheme.surfaceContainerLow
                : scheme.surfaceContainerLowest;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return scheme.onPrimaryContainer;
            }
            return scheme.onSurfaceVariant;
          }),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primaryContainer,
        labelStyle: textTheme.labelMedium?.copyWith(color: scheme.onSurface),
        secondaryLabelStyle:
            textTheme.labelMedium?.copyWith(color: scheme.onPrimaryContainer),
        checkmarkColor: scheme.onPrimaryContainer,
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return null;
          if (states.contains(WidgetState.selected)) return scheme.onPrimary;
          return scheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return null;
          if (states.contains(WidgetState.selected)) return scheme.primary;
          return scheme.surfaceContainerHighest;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return scheme.outlineVariant;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return null;
          if (states.contains(WidgetState.selected)) return scheme.primary;
          return null;
        }),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return null;
          if (states.contains(WidgetState.selected)) return scheme.primary;
          return scheme.onSurfaceVariant;
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark
            ? scheme.surfaceContainerLow
            : scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: scheme.outlineVariant,
        dragHandleSize: const Size(40, 4),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.6),
        thickness: 1,
        space: 1,
      ),
      iconTheme: IconThemeData(color: scheme.onSurface, size: 22),
    );
  }

  static final ThemeData lightTheme = _buildTheme(lightColorScheme);
  static final ThemeData darkTheme = _buildTheme(darkColorScheme);
}
