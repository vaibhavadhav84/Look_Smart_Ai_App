import 'package:advisor_app/features/customer/home_page_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:advisor_app/features/onboarding/onboarding_page.dart';

class CheckUserPage extends StatefulWidget {
  const CheckUserPage({super.key});

  @override
  State<CheckUserPage> createState() => _CheckUserPageState();
}

class _CheckUserPageState extends State<CheckUserPage> {
  bool? isFirstTime;

  @override
  void initState() {
    super.initState();
    checkFirstTime();
  }

  Future<void> checkFirstTime() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool('isNewUser') ?? true;

    setState(() {
      isFirstTime = seen;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isFirstTime == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    } else if (isFirstTime == true) {
      return const OnboardingPage();
    } else {
      return const HomePageScreen();
    }
  }
}
