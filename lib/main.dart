import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:invest_wise/screens/home_screen.dart';
import 'package:invest_wise/screens/initial_setup_screen.dart';
import 'package:invest_wise/screens/register_screen.dart';
import 'package:invest_wise/screens/splash_screen.dart';
import 'firebase_options.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
          brightness: Brightness.light,
          primary: primaryGreen,
          onPrimary: softWhite,
          secondary: secondaryBlue,
          onSecondary: softWhite,
          background: Colors.transparent,
          onBackground: Colors.black,
          surface: Colors.white.withOpacity(0.1),
          onSurface: Colors.black,
          error: Colors.red,
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: Colors.transparent,
        useMaterial3: true,
      ),
      home: SplashScreen(),
      // initialRoute: '/splash',
      routes: {
        '/splash': (context) => SplashScreen(),
        '/login': (context) => LoginScreen(),
        '/register': (context) => RegisterScreen(),
        '/home': (context) => HomeScreen(),
        '/initial-setup': (context) => InitialSetupScreen(),
        // Add any other screens here
      },
    );
  }
}
