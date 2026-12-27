import 'package:anotador/backup_and_restore/backup_and_restore.dart';
import 'package:anotador/controllers/locale_controller.dart';
import 'package:anotador/controllers/owner_controller.dart';
import 'package:anotador/controllers/theme_controller.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/pages/board_page.dart';
import 'package:anotador/pages/onboarding/onboarding_page.dart';
import 'package:anotador/pages/settings_page.dart';
import 'package:anotador/utils/app_data.dart';
import 'package:anotador/utils/audio_helper.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:introduction_screen/introduction_screen.dart';
import 'package:provider/provider.dart';
import 'package:settings_ui/settings_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _FakePlatformFile extends PlatformFile {
  _FakePlatformFile({required this.name, required this.uri});

  @override
  final String name;

  @override
  final Uri uri;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFilePickerPlatform extends FilePickerPlatform {
  _FakeFilePickerPlatform(this.result);

  final PlatformFile? result;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    return result;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppData.sharedPreferences = await SharedPreferences.getInstance();
  });

  group('BoardPage (fl_chart 1.3.2) smoke tests', () {
    testWidgets('renders LineChart and BarChart with axis labels and tooltips',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: BoardPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LineChart), findsOneWidget);
      expect(find.byType(BarChart), findsOneWidget);
      expect(find.text('Won/Lost trends'), findsOneWidget);
      expect(find.text('Results by opponent'), findsOneWidget);
      expect(find.text('SEPT'), findsOneWidget);
      expect(find.text('OCT'), findsOneWidget);
      expect(find.text('DEC'), findsOneWidget);
      expect(find.text('Bar'), findsOneWidget);
      expect(find.text('1K'), findsOneWidget);

      const page = BoardPage();
      final lineTooltipColor = page.lineTouchData1.touchTooltipData
          .getTooltipColor(LineBarSpot(
              page.lineBarsData1.first, 0, const FlSpot(1, 1)));
      expect(lineTooltipColor, Colors.blueGrey.withValues(alpha: 0.8));
    });
  });

  group('BackupAndRestore (file_picker 13.6.3) smoke tests', () {
    test('rejects canceled file picker selection with ArgumentError', () async {
      FilePickerPlatform.instance = _FakeFilePickerPlatform(null);

      await expectLater(
        BackupAndRestore.instance.restore(),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects non-.db file selection with ArgumentError', () async {
      FilePickerPlatform.instance = _FakeFilePickerPlatform(
        _FakePlatformFile(
          name: 'notes.txt',
          uri: Uri.file('/tmp/notes.txt'),
        ),
      );

      await expectLater(
        BackupAndRestore.instance.restore(),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('AudioHelper (audioplayers 6.8.1) smoke tests', () {
    setUp(() {
      const globalChannel = MethodChannel('xyz.luan/audioplayers.global');
      const playerChannel = MethodChannel('xyz.luan/audioplayers');
      const pathProviderChannel =
          MethodChannel('plugins.flutter.io/path_provider');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(globalChannel, (call) async => null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(playerChannel, (call) async => null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, (call) async {
        if (call.method == 'getTemporaryDirectory') {
          return '/tmp';
        }
        return null;
      });
    });

    tearDown(() {
      const globalChannel = MethodChannel('xyz.luan/audioplayers.global');
      const playerChannel = MethodChannel('xyz.luan/audioplayers');
      const pathProviderChannel =
          MethodChannel('plugins.flutter.io/path_provider');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(globalChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(playerChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, null);
    });

    test('constructs AudioHelper, loads audio asset, configures AudioContext, and disposes',
        () async {
      final helper = AudioHelper();
      expect(helper.ap, isA<AudioPlayer>());

      final bytes = await helper.getBytes('assets/audios/point_added.mp3');
      expect(bytes, isNotEmpty);

      final ctx = AudioContext(
        android: const AudioContextAndroid(
          audioFocus: AndroidAudioFocus.gainTransientMayDuck,
        ),
      );
      expect(ctx.android.audioFocus, AndroidAudioFocus.gainTransientMayDuck);

      await helper.dispose();
    });
  });

  group('OnBoardingPage (introduction_screen 5.0.1) smoke tests', () {
    testWidgets('renders IntroductionScreen cleanly', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<OwnerController>(
          create: (_) => OwnerController(),
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: OnBoardingPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(IntroductionScreen), findsOneWidget);
    });
  });

  group('SettingsScreen (settings_ui 4.0.2) smoke tests', () {
    testWidgets('renders SettingsList cleanly', (tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<LocaleController>(
              create: (_) => LocaleController(),
            ),
            ChangeNotifierProvider<ThemeController>(
              create: (_) => ThemeController(),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SettingsList), findsOneWidget);
    });
  });
}
