import 'package:advisor_app/features/customer/home_page_screen.dart';
import 'package:advisor_app/features/onboarding/screens/brands_screen.dart';
import 'package:advisor_app/features/onboarding/screens/desired_style_screen.dart';
import 'package:advisor_app/features/onboarding/screens/first_splash_screen.dart';
import 'package:advisor_app/features/onboarding/screens/gender_selection_screen.dart';
import 'package:advisor_app/features/onboarding/screens/work_occupation_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _controller = PageController();
  int currentIndex = 0;
  String? selectedGender; // Male/Female
  String? selectedOccupation; // e.g., Student, Professional
  List<String> selectedBrands = []; // At least empty list
  String? selectedStyle; // e.g., Minimalist

  final List<Widget> screens = const [
    FirstSplashPage(),
    MaleFemaleScreen(),
    WorkOccupationScreen(),
    BrandsScreen(),
    DesiredStyleScreen(),
  ];

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'onboardingCompleted': true,
        'completedAt': DateTime.now(),
        'isNewUser': false,
        'personalization': {
          'gender': selectedGender ?? '-',
          'occupation': selectedOccupation ?? '-',
          'brands': selectedBrands,
          'style': selectedStyle ?? '-',
        },
      }, SetOptions(merge: true));
    }

    await prefs.setBool('isNewUser', false);

    // Navigate to home
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomePageScreen()),
      (route) => false,
    );
  }

  void nextPage() {
    if (currentIndex < screens.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          PageView.builder(
            controller: _controller,
            onPageChanged: (index) {
              setState(() => currentIndex = index);
            },
            itemCount: screens.length,
            itemBuilder: (context, index) => screens[index],
          ),

          // Bottom controls
          //   Positioned(
          //     bottom: 40,
          //     left: 20,
          //     right: 20,
          //     child: Row(
          //       mainAxisAlignment: MainAxisAlignment.spaceBetween,
          //       children: [
          //         // Skip Button
          //         if (currentIndex != screens.length - 1)
          //           TextButton(
          //             onPressed: completeOnboarding,
          //             child: const Text(
          //               "Skip",
          //               style: TextStyle(fontSize: 16, color: Colors.grey),
          //             ),
          //           )
          //         else
          //           const SizedBox(width: 70),

          //         // Dots Indicator
          //         Row(
          //           mainAxisAlignment: MainAxisAlignment.center,
          //           children: List.generate(
          //             screens.length,
          //             (index) => AnimatedContainer(
          //               duration: const Duration(milliseconds: 250),
          //               margin: const EdgeInsets.symmetric(horizontal: 4),
          //               height: 8,
          //               width: currentIndex == index ? 20 : 8,
          //               decoration: BoxDecoration(
          //                 color: currentIndex == index
          //                     ? Colors.black
          //                     : Colors.grey.shade400,
          //                 borderRadius: BorderRadius.circular(8),
          //               ),
          //             ),
          //           ),
          //         ),

          //         // Next / Get Started
          //         ElevatedButton(
          //           style: ElevatedButton.styleFrom(
          //             backgroundColor: Colors.black,
          //             foregroundColor: Colors.white,
          //             shape: RoundedRectangleBorder(
          //               borderRadius: BorderRadius.circular(30),
          //             ),
          //           ),
          //           onPressed: nextPage,
          //           child: Text(
          //             currentIndex == screens.length - 1 ? "Get Started" : "Next",
          //           ),
          //         ),
          //       ],
          //     ),
          //   ),
        ],
      ),
    );
  }
}
