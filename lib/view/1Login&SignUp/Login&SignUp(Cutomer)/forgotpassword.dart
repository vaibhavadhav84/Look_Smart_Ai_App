import 'dart:async';
import 'package:advisor_app/Auth_Services/auth_services.dart';
import 'package:advisor_app/custom_widget/custom_snackbar.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Cutomer)/googlelogin.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Cutomer)/sign_up_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:google_fonts/google_fonts.dart';

class ForgotPasswordwithEmail extends StatefulWidget {
  const ForgotPasswordwithEmail({super.key});

  @override
  State<ForgotPasswordwithEmail> createState() =>
      _ForgotPasswordwithEmailState();
}

class _ForgotPasswordwithEmailState extends State<ForgotPasswordwithEmail>
    with SingleTickerProviderStateMixin {
  late AnimationController _logoController;
  late Animation<double> _logoAnimation;
  final PageController _pageController = PageController();
  late Timer _sliderTimer;

  TextEditingController emailController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // Floating logo animation
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _logoAnimation = Tween<double>(begin: 0, end: 15).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );

    // Auto-slide PageView every 3 seconds
    _sliderTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_pageController.hasClients) {
        int nextPage = (_pageController.page?.round() ?? 0) + 1;
        nextPage = nextPage % 3;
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
    _sliderTimer.cancel();
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const SizedBox(height: 40),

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

                // PageView Slider with fade effect
                SizedBox(
                  height: 250,
                  width: screenWidth,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: 3,
                    itemBuilder: (context, index) {
                      final images = [
                        "assets/images/shirt1.png",
                        "assets/images/shoesimage.png",
                        "assets/images/watchimage.png",
                      ];
                      return AnimatedBuilder(
                        animation: _pageController,
                        builder: (context, child) {
                          double opacity =
                              (_pageController.page ?? 0).round() == index
                              ? 1.0
                              : 0.3;
                          return AnimatedOpacity(
                            duration: const Duration(milliseconds: 500),
                            opacity: opacity,
                            child: Image.asset(
                              images[index],
                              fit: BoxFit.cover,
                            ),
                          );
                        },
                      );
                    },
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

                // Forgot Password Form
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 0),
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

                // Account Navigation
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => LoginNewAccountwithEmail(),
                            ),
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
                              builder: (context) => GoogleLoginScreenMainPage(),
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

                // // Sign In With Google
                // GestureDetector(
                //   onTap: () async {
                //     try {
                //       final user = await AuthService().signInWithGoogle();
                //       if (user != null && context.mounted) {
                //         CustomSnackbar().showCustomSnacker(
                //           context,
                //           "Signed in as ${user.displayName}",
                //           bgColor: Colors.green,
                //         );
                //         // Navigate to Home Screen
                //       }
                //     } catch (e) {
                //       if (!context.mounted) return;
                //       CustomSnackbar().showCustomSnacker(
                //         context,
                //         "Google Sign-In failed",
                //         bgColor: Colors.red,
                //       );
                //     }
                //   },
                //   child: Container(
                //     height: 50,
                //     width: 280,
                //     decoration: BoxDecoration(
                //       color: Colors.white,
                //       borderRadius: BorderRadius.circular(40),
                //       boxShadow: [
                //         BoxShadow(
                //           color: Colors.black12,
                //           blurRadius: 10,
                //           offset: const Offset(0, 5),
                //         ),
                //       ],
                //     ),
                //     child: Row(
                //       mainAxisAlignment: MainAxisAlignment.center,
                //       children: [
                //         Image.asset(
                //           "assets/images/logo/googlelogo.png",
                //           height: 28,
                //         ),
                //         const SizedBox(width: 10),
                //         Text(
                //           "Sign in with Google",
                //           style: GoogleFonts.poppins(
                //             fontSize: 17,
                //             fontWeight: FontWeight.w600,
                //             color: const Color(0xff3f2b96),
                //           ),
                //         ),
                //       ],
                //     ),
                //   ),
                // ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
