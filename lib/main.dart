import 'package:advisor_app/splash_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  //  Initialize Firebase
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyBojReRSfJ9fgldCibH1XL6XHPYNR042ik",
        appId: "com.example.advisor_app",
        messagingSenderId: "174696503681",
        projectId: "styleai-93d10",
        storageBucket: "styleai-93d10.firebasestorage.app",
      ),
    );
  }

  await dotenv.load(fileName: ".env");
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
