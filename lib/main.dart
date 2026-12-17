import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_utils.dart';
import 'homepage.dart';
import 'onboarding_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Onboarding is only for the first launch. After the user taps
  // "Get Started" once, the app opens straight on the home screen.
  final prefs = await SharedPreferences.getInstance();
  final showOnboarding = prefs.getBool(AppPrefs.showOnboarding) ?? true;

  runApp(MyApp(showOnboarding: showOnboarding));
}

class MyApp extends StatelessWidget {
  final bool showOnboarding;

  const MyApp({super.key, required this.showOnboarding});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
      ),
      home: showOnboarding ? const OnboardingPage() : const HomePage(),
      routes: {
        '/onboarding': (context) => const OnboardingPage(),
        '/home': (context) => const HomePage(),
      },
    );
  }
}
