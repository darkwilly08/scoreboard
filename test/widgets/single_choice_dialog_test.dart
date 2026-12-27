import 'package:anotador/widgets/dialogs/single_choice_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('SingleChoiceDialog displays options and returns tapped choice',
      (WidgetTester tester) async {
    String? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                const dialog = SingleChoiceDialog<String>(
                  title: Text('Pick a score'),
                  items: ['15', '24', '30'],
                  selected: '15',
                );
                result = await dialog.show(context);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Pick a score'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);

    final radioGroup =
        tester.widget<RadioGroup<String>>(find.byType(RadioGroup<String>));
    expect(radioGroup.groupValue, equals('15'));

    await tester.tap(find.text('30'));
    await tester.pumpAndSettle();

    expect(result, equals('30'));
    expect(find.byType(AlertDialog), findsNothing);
  });
}
