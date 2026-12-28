import 'package:anotador/controllers/locale_controller.dart';
import 'package:anotador/controllers/owner_controller.dart';
import 'package:anotador/controllers/settings_controller.dart';
import 'package:anotador/controllers/theme_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/pages/onboarding/onboarding_page.dart';
import 'package:anotador/pages/settings_page.dart';
import 'package:anotador/themes/app_theme.dart';
import 'package:anotador/utils/app_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppData.sharedPreferences = await SharedPreferences.getInstance();
  });

  group('2026 Redesign hardening tests', () {
    testWidgets(
        'OnBoardingPage renders cleanly at 320px width and 200% text scale in dark mode',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ChangeNotifierProvider<OwnerController>(
          create: (_) => OwnerController(),
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2.0),
              ),
              child: child!,
            ),
            home: const OnBoardingPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(FilledButton), findsOneWidget);
    });

    testWidgets('SettingsScreen toggles Light and Dark theme smoothly',
        (tester) async {
      final themeController = ThemeController();
      final settingsController = SettingsController();
      expect(themeController.isDarkMode, isTrue);
      expect(settingsController.requireLongPressForQuickScore, isTrue);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<LocaleController>(
              create: (_) => LocaleController(),
            ),
            ChangeNotifierProvider<ThemeController>.value(
              value: themeController,
            ),
            ChangeNotifierProvider<SettingsController>.value(
              value: settingsController,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();

      expect(themeController.isDarkMode, isFalse);

      await tester.tap(find.text('Require long press'));
      await tester.pumpAndSettle();

      expect(settingsController.requireLongPressForQuickScore, isFalse);
      expect(
        AppData.sharedPreferences.getBool('requireLongPressForQuickScore'),
        isFalse,
      );
    });

    testWidgets('AppEmptyState renders icon, copy, and primary CTA button',
        (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: AppEmptyState(
              icon: LucideIcons.dices,
              title: 'No games yet',
              subtitle: 'Create a custom game to start tracking scores.',
              actionLabel: 'New game',
              onAction: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('No games yet'), findsOneWidget);
      await tester.tap(find.text('New game'));
      await tester.pump();
      expect(tapped, isTrue);
    });
  });
}
