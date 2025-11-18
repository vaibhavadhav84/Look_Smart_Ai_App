import 'package:advisor_app/Auth_Services/auth_services.dart';
import 'package:advisor_app/custom_widget/custom_snackbar.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Admin)/admin_sign_in_withemailpass.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Admin)/admin_sign_up.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'dart:async';
import 'package:google_fonts/google_fonts.dart';

class AdminForgot extends StatefulWidget {
  const AdminForgot({super.key});

  @override
  State<AdminForgot> createState() => _AdminForgotState();
}

class _AdminForgotState extends State<AdminForgot>
    with SingleTickerProviderStateMixin {
  late AnimationController _logoController;
  late Animation<double> _logoAnimation;
  final PageController _pageController = PageController();

  //
  TextEditingController emailController = TextEditingController();

  @override
  void initState() {
    super.initState();

    //  Floating logo animation
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _logoAnimation = Tween<double>(begin: 0, end: 15).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );

    //  Auto-slide PageView
    Timer.periodic(const Duration(seconds: 3), (Timer timer) {
      if (_pageController.hasClients) {
        int nextPage = _pageController.page?.round() ?? 0;
        nextPage = (nextPage + 1) % 3;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _logoController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 60),

            // Floating Logo
            AnimatedBuilder(
              animation: _logoAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _logoAnimation.value),
                  child: child,
                );
              },
              child: Center(
                child: Container(
                  height: 120,
                  width: 120,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.blueGrey, Colors.blueAccent],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(150),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(150),
                    child: Image.asset("assets/images/splash2.png"),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 25),

            //  PageView Slider
            SizedBox(
              height: 250,
              width: screenWidth,
              child: PageView(
                controller: _pageController,
                children: [
                  Image.asset("assets/images/shirt1.png"),
                  Image.asset("assets/images/shoesimage.png"),
                  Image.asset("assets/images/watchimage.png"),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SmoothPageIndicator(
              controller: _pageController,
              count: 3,
              effect: const ExpandingDotsEffect(
                activeDotColor: Colors.white,
                dotColor: Colors.grey,
                dotHeight: 10,
                dotWidth: 10,
                spacing: 8,
                expansionFactor: 3,
              ),
            ),
            const SizedBox(height: 20),

            //  Forgot Password Form
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 12,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    "Forgot Password",
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 25),
                  TextField(
                    controller: emailController,
                    decoration: InputDecoration(
                      labelText: "Email",
                      hintText: "Enter your email",
                      prefixIcon: const Icon(Icons.email),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                  const SizedBox(height: 25),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(screenWidth * 0.7, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: const Color(0xff3f2b96),
                    ),
                    onPressed: () async {
                      final authService = AuthService();
                      try {
                        await authService.sendPasswordResetEmail(
                          emailController.text.trim(),
                        );
                        // //////////////
                        if (!context.mounted) return;
                        CustomSnackbar().showCustomSnacker(
                          context,
                          "Password reset link sent! Check your email.",
                          bgColor: Colors.green,
                        );
                      } on FirebaseAuthException catch (error) {
                        CustomSnackbar().showCustomSnacker(
                          context,
                          error.message ?? "Failed to send reset email",
                          bgColor: Colors.red,
                        );
                      }
                    },

                    child: Text(
                      "Reset Password",
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            //  Account Navigation
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (context) => AdminSignUp()),
                      );
                    },
                    child: Text(
                      "Don't have an account",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                        decoration: TextDecoration.underline,
                        decorationThickness: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "|",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => AdminLoginScreenwithEmail(),
                        ),
                      );
                    },
                    child: Text(
                      "Login",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                        decoration: TextDecoration.underline,
                        decorationThickness: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
