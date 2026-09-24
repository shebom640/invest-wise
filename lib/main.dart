import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:invest_wise/screens/goal_setup_screen.dart';
import 'package:invest_wise/screens/home_screen.dart';
import 'package:invest_wise/screens/initial_setup_screen.dart';
import 'package:invest_wise/screens/recommendation_screen.dart';
import 'package:invest_wise/screens/register_screen.dart';
import 'package:invest_wise/screens/splash_screen.dart';
import 'firebase_options.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("Dotenv load notice: $e");
  }
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  static const Color primaryGreen = Color(0xFF2E7D32);
  static const Color secondaryBlue = Color(0xFF1565C0);
  static const Color softWhite = Color(0xFFF5F5F5);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Invest Wise',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme(
          brightness: Brightness.dark,
          primary: primaryGreen,
          onPrimary: softWhite,
          secondary: secondaryBlue,
          onSecondary: softWhite,
          background: const Color(0xFF1B1E2C),
          onBackground: Colors.white,
          surface: Colors.white.withOpacity(0.1),
          onSurface: Colors.white,
          error: Colors.redAccent,
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(0xFF1B1E2C),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => HomeScreen(),
        '/initial-setup': (context) => InitialSetupScreen(),
        '/goal-setup': (context) => GoalSetupScreen(),
        '/recommendation': (context) => RecommendationScreen(),
      },
    );
  }
}

