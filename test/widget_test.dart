import 'package:anotador/main.dart';
import 'package:anotador/pages/onboarding/onboarding_page.dart';
import 'package:anotador/splashes/landing.dart';
import 'package:anotador/utils/app_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('MyApp renders LandingScreen and OnBoardingPage on first launch',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    AppData.sharedPreferences = await SharedPreferences.getInstance();

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.byType(LandingScreen), findsOneWidget);
    expect(find.byType(OnBoardingPage), findsOneWidget);
  });
}
