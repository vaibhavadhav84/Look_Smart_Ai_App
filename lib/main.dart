import 'package:advisor_app/features/splash/splash_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase using native platform config (e.g. google-services.json)
  if (Firebase.apps.isEmpty) {
    try {
      await Firebase.initializeApp();
    } on FirebaseException catch (e) {
      if (e.code != 'duplicate-app') {
        debugPrint('Firebase initialization error: ${e.message}');
      }
    } catch (e) {
      debugPrint('Firebase initialization error: $e');
    }
  }

  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint('dotenv load warning: $e');
  }
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: GlobalKey<NavigatorState>(),
      debugShowCheckedModeBanner: false,
      home: SplashScreen(),
    );
  }
}
