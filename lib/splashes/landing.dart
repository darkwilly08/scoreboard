import 'package:anotador/controllers/owner_controller.dart';
import 'package:anotador/design_system/tokens.dart';
import 'package:anotador/pages/home.dart';
import 'package:anotador/pages/onboarding/onboarding_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isOnboardingCompleted = context.select<OwnerController, bool>(
      (controller) => controller.isOnboardingCompleted,
    );

    return AnimatedSwitcher(
      duration: AppMotion.durationOf(context, AppMotion.standard),
      switchInCurve: AppMotion.decelerate,
      switchOutCurve: AppMotion.accelerate,
      child: isOnboardingCompleted
          ? const HomeScreen(key: ValueKey('home'))
          : const OnBoardingPage(key: ValueKey('onboarding')),
    );
  }
}
