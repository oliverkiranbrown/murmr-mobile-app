

import 'package:hooks_riverpod/hooks_riverpod.dart';

enum OnboardingPage {
  welcome,
  onboarding,
  signup,
  otp,
  notifications,
  contacts,
  location,
}

final onboardingPageProvider = 
  NotifierProvider.autoDispose<OnboardingPageNotifier, OnboardingPage>(
    OnboardingPageNotifier.new
  );

class OnboardingPageNotifier extends Notifier<OnboardingPage> {
  @override
  OnboardingPage build() {
    return OnboardingPage.welcome;
  }

  void next() {
    final pages = OnboardingPage.values;
    final nextIndex = state.index + 1;
    if (nextIndex < pages.length) {
      state = pages[nextIndex]; 
    }
  }

  void back() {
    final pages = OnboardingPage.values;
    final prevIndex = state.index - 1;
    if (prevIndex >= 0) {
      state = pages[prevIndex]; 
    }
  }

  void goTo(OnboardingPage page) {
    state = page;
  }
}