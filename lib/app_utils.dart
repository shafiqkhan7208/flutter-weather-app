import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'onboarding_page.dart';

/// Shared names for the settings saved on the phone, so every page
/// reads and writes exactly the same keys.
class AppPrefs {
  static const String showOnboarding = 'showOnboarding';
  static const String isCelsius = 'isCelsius';
  static const String is24HourFormat = 'is24HourFormat';
  static const String windInMph = 'windInMph';
  static const String lastCity = 'lastCity';
  static const String flatDesign = 'flatDesign';
}

class AppUtils {
  /// Clears every saved setting and goes back to the onboarding screens.
  static Future<void> resetApp(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const OnboardingPage()),
      (route) => false,
    );
  }
}
