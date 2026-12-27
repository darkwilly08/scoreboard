import 'package:anotador/fragments/user_list.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrapWithApp(Widget child) {
    return MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );
  }

  final sampleUsers = [
    User(id: 0, name: 'Willy', initial: 'W', favorite: true),
    User(id: 1, name: 'Ana', initial: 'A', favorite: true),
    User(id: 2, name: 'Carlos', initial: 'C', favorite: false),
  ];

  testWidgets('shows favorites visible and other players collapsed by default',
      (tester) async {
    await tester.pumpWidget(
      wrapWithApp(UserList(users: sampleUsers)),
    );

    expect(find.text('Favoritos'), findsOneWidget);
    expect(find.text('Otros jugadores (1)'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Carlos'), findsNothing);

    await tester.tap(find.text('Otros jugadores (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Carlos'), findsOneWidget);
  });

  testWidgets('search query filters and expands matching other players',
      (tester) async {
    await tester.pumpWidget(
      wrapWithApp(UserList(users: sampleUsers, searchQuery: 'car')),
    );

    expect(find.text('Otros jugadores (1)'), findsOneWidget);
    expect(find.text('Carlos'), findsOneWidget);
    expect(find.text('Ana'), findsNothing);
  });
}
