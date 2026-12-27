import 'package:anotador/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTheme (2026 Material 3)', () {
    testWidgets(
        'lightTheme configures M3 surfaceContainer hierarchy, predictive back, and controls',
        (WidgetTester tester) async {
      final theme = AppTheme.lightTheme;

      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, equals(Brightness.light));
      expect(theme.scaffoldBackgroundColor, equals(theme.colorScheme.surface));
      expect(
        theme.dialogTheme.backgroundColor,
        equals(theme.colorScheme.surfaceContainerLowest),
      );
      expect(
        theme.pageTransitionsTheme.builders[TargetPlatform.android],
        isA<PredictiveBackPageTransitionsBuilder>(),
      );
      expect(
        theme.checkboxTheme.fillColor?.resolve({WidgetState.selected}),
        equals(theme.colorScheme.primary),
      );
      expect(
        theme.checkboxTheme.fillColor?.resolve({WidgetState.disabled}),
        isNull,
      );
      expect(
        theme.radioTheme.fillColor?.resolve({WidgetState.selected}),
        equals(theme.colorScheme.primary),
      );
      expect(
        theme.switchTheme.thumbColor?.resolve({WidgetState.selected}),
        equals(theme.colorScheme.onPrimary),
      );
      expect(
        theme.switchTheme.trackColor?.resolve({WidgetState.selected}),
        equals(theme.colorScheme.primary),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Column(
              children: [
                Checkbox(value: true, onChanged: (_) {}),
                Switch(value: true, onChanged: (_) {}),
              ],
            ),
          ),
        ),
      );

      final scaffoldContext = tester.element(find.byType(Scaffold));
      expect(
        Theme.of(scaffoldContext).scaffoldBackgroundColor,
        equals(AppTheme.lightColorScheme.surface),
      );
      expect(
        Theme.of(scaffoldContext).colorScheme.surfaceContainerLow,
        equals(AppTheme.lightColorScheme.surfaceContainerLow),
      );
    });

    testWidgets(
        'darkTheme configures M3 dark tonal surfaces and predictive back',
        (WidgetTester tester) async {
      final theme = AppTheme.darkTheme;

      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, equals(Brightness.dark));
      expect(theme.scaffoldBackgroundColor, equals(theme.colorScheme.surface));
      expect(
        theme.dialogTheme.backgroundColor,
        equals(theme.colorScheme.surfaceContainerHigh),
      );
      expect(
        theme.pageTransitionsTheme.builders[TargetPlatform.android],
        isA<PredictiveBackPageTransitionsBuilder>(),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: Text('Dark Mode'),
          ),
        ),
      );

      final scaffoldContext = tester.element(find.byType(Scaffold));
      expect(
        Theme.of(scaffoldContext).scaffoldBackgroundColor,
        equals(AppTheme.darkColorScheme.surface),
      );
      expect(
        Theme.of(scaffoldContext).colorScheme.surfaceContainerHigh,
        equals(AppTheme.darkColorScheme.surfaceContainerHigh),
      );
    });
  });
}
