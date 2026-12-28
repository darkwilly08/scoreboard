import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/controllers/locale_controller.dart';
import 'package:anotador/controllers/match_controller.dart';
import 'package:anotador/controllers/owner_controller.dart';
import 'package:anotador/controllers/settings_controller.dart';
import 'package:anotador/controllers/stats_controller.dart';
import 'package:anotador/controllers/theme_controller.dart';
import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/pages/board/filter_page.dart';
import 'package:anotador/pages/board/raw_table_page.dart';
import 'package:anotador/pages/game_settings.dart';
import 'package:anotador/pages/match_preparation_page.dart';
import 'package:anotador/pages/match_types/game_match_page.dart';
import 'package:anotador/pages/onboarding/onboarding_page.dart';
import 'package:anotador/pages/settings_page.dart';
import 'package:anotador/pages/users_page.dart';
import 'package:anotador/routes/routes.dart';
import 'package:anotador/splashes/landing.dart';
import 'package:anotador/themes/app_theme.dart';
import 'package:anotador/utils/app_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );
  await AppData.init();
  runApp(
    const RestartWidget(
      child: MyApp(),
    ),
  );
}

class RestartWidget extends StatefulWidget {
  const RestartWidget({super.key, required this.child});

  final Widget child;

  static void restartApp(BuildContext context) {
    context.findAncestorStateOfType<RestartWidgetState>()?.restartApp();
  }

  @override
  RestartWidgetState createState() => RestartWidgetState();
}

class RestartWidgetState extends State<RestartWidget> {
  Key key = UniqueKey();

  void restartApp() {
    setState(() {
      key = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: key,
      child: widget.child,
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeController>(
          create: (_) => ThemeController(),
        ),
        ChangeNotifierProvider<LocaleController>(
          create: (_) => LocaleController(),
        ),
        ChangeNotifierProvider<SettingsController>(
          create: (_) => SettingsController(),
        ),
        ChangeNotifierProvider<UserController>(
          create: (_) => UserController(),
        ),
        ChangeNotifierProvider<GameController>(
          create: (_) => GameController(),
        ),
        ChangeNotifierProxyProvider<GameController, MatchController>(
          update: (context, gameController, matchController) =>
              matchController!.update(gameController),
          create: (BuildContext context) => MatchController(),
        ),
        ChangeNotifierProvider<OwnerController>(
          create: (_) => OwnerController(),
        ),
        ChangeNotifierProvider<StatsController>(
          create: (_) => StatsController(),
        ),
      ],
      child: const _AnotadorMaterialApp(),
    );
  }
}

class _AnotadorMaterialApp extends StatelessWidget {
  const _AnotadorMaterialApp();

  @override
  Widget build(BuildContext context) {
    final isDarkMode = context.select<ThemeController, bool>(
      (controller) => controller.isDarkMode,
    );
    final locale = context.select<LocaleController, Locale>(
      (controller) => controller.locale,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      onGenerateTitle: (BuildContext context) =>
          AppLocalizations.of(context)!.title,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const LandingScreen(),
      onGenerateRoute: (RouteSettings routeSettings) {
        final routes = <String, WidgetBuilder>{
          Routes.onboarding: (context) => const OnBoardingPage(),
          Routes.settings: (context) => const SettingsScreen(),
          Routes.users: (context) => const UsersScreen(),
          Routes.matchPreparation: (context) => MatchPreparationScreen(
                selectedGame: routeSettings.arguments as Game,
              ),
          Routes.matchBoard: (context) => const GameMatchScreen(),
          Routes.gameSettings: (context) {
            final args = (routeSettings.arguments ?? {'isNew': false})
                as Map<String, dynamic>;
            final bool isNew =
                args.containsKey('isNew') ? args['isNew'] as bool : false;

            return GameSettings(isNew: isNew);
          },
          Routes.boardTable: (context) => const RawTablePage(),
          Routes.filters: (context) => const FilterPage(),
        };
        final WidgetBuilder builder = routes[routeSettings.name]!;
        return MaterialPageRoute(
          settings: routeSettings,
          builder: (ctx) => builder(ctx),
        );
      },
    );
  }
}
