import 'package:anotador/themes/app_theme.dart';
import 'package:anotador/widgets/custom_text_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'CustomTextButton renders uppercased text, uses secondary foregroundColor, and invokes onTap',
      (WidgetTester tester) async {
    bool tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: CustomTextButton(
            text: 'accept',
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('ACCEPT'), findsOneWidget);

    final textButton = tester.widget<TextButton>(find.byType(TextButton));
    final foregroundColor =
        textButton.style?.foregroundColor?.resolve(<WidgetState>{});
    expect(foregroundColor, equals(AppTheme.lightTheme.colorScheme.secondary));

    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(tapped, isTrue);
  });
}
