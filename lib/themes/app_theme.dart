import 'package:anotador/constants/const_variables.dart';
import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();
  static const lightBackgroundColor = Color(0xFFFFFFFF);
  static const lightSurfaceColor = Color(0xFFFFFFFF);
  static const lightSecondaryColor = Color(0xFF018786);
  static const lightSecondaryDarkerColor = Color(0xFF018786);
  static const lightFontColor = Color(0xFF000000);
  static const backgroundColor = Color(0xFF121212);
  static const surfaceColor = Color(0xFF1E1E1E);
  static const secondaryColor = Color(0xFF63FFDB);
  static const secondaryDarkerColor = Color(0xFF03DAC5);
  static const fontColor = Color(0xFFE5E5E5);

  static final ThemeData lightTheme = ThemeData.light().copyWith(
    appBarTheme: const AppBarTheme(
      titleTextStyle: TextStyle(color: lightFontColor),
      iconTheme: IconThemeData(color: lightFontColor),
    ),
    scaffoldBackgroundColor: lightBackgroundColor,
    canvasColor: lightSurfaceColor,
    cardColor: lightSurfaceColor,
    dialogTheme: const DialogThemeData(
      backgroundColor: lightSurfaceColor,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color?>(
        (Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return null;
          }
          if (states.contains(WidgetState.selected)) {
            return lightSecondaryColor;
          }
          return null;
        },
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color?>(
        (Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return null;
          }
          if (states.contains(WidgetState.selected)) {
            return lightSecondaryColor;
          }
          return null;
        },
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith<Color?>(
        (Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return null;
          }
          if (states.contains(WidgetState.selected)) {
            return lightSecondaryColor;
          }
          return null;
        },
      ),
      trackColor: WidgetStateProperty.resolveWith<Color?>(
        (Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return null;
          }
          if (states.contains(WidgetState.selected)) {
            return lightSecondaryColor;
          }
          return null;
        },
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      foregroundColor: lightBackgroundColor,
    ),
    colorScheme: const ColorScheme.light().copyWith(
      primary: lightSecondaryDarkerColor,
      secondary: lightSecondaryDarkerColor,
      primaryContainer: lightSurfaceColor,
      secondaryContainer: lightSecondaryDarkerColor,
    ),
    textTheme: Typography.blackCupertino.apply(
      fontFamily: AppConstants.fontFamily,
    ),
    primaryTextTheme: ThemeData.light().textTheme.apply(
          bodyColor: lightFontColor,
          fontFamily: AppConstants.fontFamily,
        ),
    iconTheme: const IconThemeData().copyWith(color: lightFontColor),
  );

  static final ThemeData darkTheme = ThemeData.dark().copyWith(
    scaffoldBackgroundColor: backgroundColor,
    canvasColor: surfaceColor,
    cardColor: surfaceColor,
    dialogTheme: const DialogThemeData(
      backgroundColor: surfaceColor,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      foregroundColor: backgroundColor,
    ),
    colorScheme: const ColorScheme.dark().copyWith(
      primary: secondaryDarkerColor,
      secondary: secondaryDarkerColor,
      primaryContainer: surfaceColor,
      secondaryContainer: secondaryDarkerColor,
    ),
    textTheme: Typography.whiteHelsinki.apply(
      bodyColor: fontColor,
      fontFamily: AppConstants.fontFamily,
    ),
    primaryTextTheme: ThemeData.dark().textTheme.apply(
          fontFamily: AppConstants.fontFamily,
        ),
    iconTheme: const IconThemeData().copyWith(color: fontColor),
  );
}
