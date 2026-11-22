

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:murmr_mobile_app/app/features/onboarding/pages/contacts.dart';
import 'package:murmr_mobile_app/app/features/onboarding/pages/location.dart';
import 'package:murmr_mobile_app/app/features/onboarding/pages/notifications.dart';
import 'package:murmr_mobile_app/app/features/onboarding/pages/onboarding.dart';
import 'package:murmr_mobile_app/app/features/onboarding/pages/otp.dart';
import 'package:murmr_mobile_app/app/features/onboarding/pages/sign_up.dart';
import 'package:murmr_mobile_app/app/features/onboarding/pages/welcome.dart';
import 'package:murmr_mobile_app/shared/providers/onboarding_flow_provider.dart';
import 'package:shadcn_flutter/shadcn_flutter_experimental.dart';

class OnboardingFlow extends ConsumerWidget {
  const OnboardingFlow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    final page = ref.watch(onboardingPageProvider);

    Widget screen;

    switch (page) {
      case OnboardingPage.welcome:
        screen = WelcomeScreen(
          key: const ValueKey('welcome'),
          index: page.index,
          length: OnboardingPage.values.length,
        );
        break;

      case OnboardingPage.onboarding:
        screen = OnboardingScreen(
          key: const ValueKey('onboarding'),
          index: page.index,
          length: OnboardingPage.values.length,
        );
        break;

      case OnboardingPage.signup:
        screen = SignupScreen(
          key: const ValueKey('signup'),
          index: page.index,
          length: OnboardingPage.values.length,
        );
        break;

      case OnboardingPage.otp:
        screen = OtpScreen(
          key: const ValueKey('otp'),
          index: page.index,
          length: OnboardingPage.values.length,
        );
        break;

      case OnboardingPage.notifications:
        screen = NotificationsPermissionScreen(
          key: const ValueKey('notifications'),
          index: page.index,
          length: OnboardingPage.values.length,
        );
        break;

      case OnboardingPage.contacts:
        screen = ContactPermissionScreen(
          key: const ValueKey('contacts'),
          index: page.index,
          length: OnboardingPage.values.length,
        );
        break;

      case OnboardingPage.location:
        screen = LocationPermissionScreen(
          key: const ValueKey('location'),
          index: page.index,
          length: OnboardingPage.values.length,
        );
        break;
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),

      transitionBuilder: (child, animation) {

        final slide = Tween<Offset>(
          begin: const Offset(0.2, 0),
          end: Offset.zero,
        ).animate(animation);

        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: slide,
            child: child,
          ),  
        );
      },

      child: screen,
    );
  }
}