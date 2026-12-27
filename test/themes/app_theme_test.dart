import 'package:anotador/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTheme', () {
    testWidgets('lightTheme configures expected colors and control themes',
        (WidgetTester tester) async {
      final theme = AppTheme.lightTheme;

      expect(theme.scaffoldBackgroundColor, equals(const Color(0xFFFFFFFF)));
      expect(theme.dialogTheme.backgroundColor, equals(const Color(0xFFFFFFFF)));
      expect(
        theme.checkboxTheme.fillColor?.resolve({WidgetState.selected}),
        equals(AppTheme.lightSecondaryColor),
      );
      expect(
        theme.checkboxTheme.fillColor?.resolve({WidgetState.disabled}),
        isNull,
      );
      expect(
        theme.radioTheme.fillColor?.resolve({WidgetState.selected}),
        equals(AppTheme.lightSecondaryColor),
      );
      expect(
        theme.switchTheme.thumbColor?.resolve({WidgetState.selected}),
        equals(AppTheme.lightSecondaryColor),
      );
      expect(
        theme.switchTheme.trackColor?.resolve({WidgetState.selected}),
        equals(AppTheme.lightSecondaryColor),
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
        equals(AppTheme.lightBackgroundColor),
      );
      expect(
        Theme.of(scaffoldContext).dialogTheme.backgroundColor,
        equals(AppTheme.lightSurfaceColor),
      );
    });

    testWidgets('darkTheme preserves scaffold and dialog background colors',
        (WidgetTester tester) async {
      final theme = AppTheme.darkTheme;

      expect(theme.scaffoldBackgroundColor, equals(const Color(0xFF121212)));
      expect(theme.dialogTheme.backgroundColor, equals(const Color(0xFF1E1E1E)));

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
        equals(const Color(0xFF121212)),
      );
      expect(
        Theme.of(scaffoldContext).dialogTheme.backgroundColor,
        equals(const Color(0xFF1E1E1E)),
      );
    });
  });
}
