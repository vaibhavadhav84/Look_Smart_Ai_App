import 'package:advisor_app/Auth_Services/auth_services.dart';
import 'package:advisor_app/custom_widget/custom_snackbar.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Admin)/admin_sign_in_withemailpass.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Cutomer)/sign_in_withemailpass.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Store_Owner)/storeowner_forgot_password.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Store_Owner)/storeowner_sign_up.dart';
import 'package:advisor_app/view/StoreOwner/shopkeeperfolder/bottom_navbar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:google_fonts/google_fonts.dart';

import 'dart:async';

class StoreOwnerLoginwithEmail extends StatefulWidget {
  const StoreOwnerLoginwithEmail({super.key});

  @override
  State<StoreOwnerLoginwithEmail> createState() =>
      _StoreOwnerLoginwithEmailState();
}

class _StoreOwnerLoginwithEmailState extends State<StoreOwnerLoginwithEmail>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late AnimationController _logoController;
  late Animation<double> _logoAnimation;
  Timer? _autoSlideTimer; // 🚀 Make timer nullable

  String _selectedRole = "StoreOwnerAdmin";

  // 🚀 Add loading state
  bool _isLoading = false;

  // Textcontroller
  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // Floating logo animation (up-down smooth motion)
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _logoAnimation = Tween<double>(begin: 0, end: 15).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );

    // 🚀 Auto-slide PageView every 3 seconds with proper timer management
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 3), (Timer timer) {
      if (_pageController.hasClients && mounted) {
        // 🚀 Add mounted check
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
    _autoSlideTimer?.cancel(); // 🚀 Cancel timer properly
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _navigateToRole(String value) {
    if (_isLoading) return; // 🚀 Prevent navigation during loading

    Widget nextPage;
    if (value == "Admin") {
      nextPage = const AdminLoginScreenwithEmail();
    } else if (value == "StoreOwnerAdmin") {
      nextPage = const StoreOwnerLoginwithEmail();
    } else {
      nextPage = const LoginScreenMainPagewithEmail();
    }

    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) => nextPage,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("You're in $value mode"),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.blueAccent.shade400,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff0F2027), Color(0xff2C5364)],
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 40),
              // Floating Logo
              Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 150.0),
                    child: SizedBox(
                      height: 140,
                      child: AnimatedBuilder(
                        animation: _logoAnimation,
                        builder: (context, child) {
                          return Transform.translate(
                            offset: Offset(0, _logoAnimation.value),
                            child: child,
                          );
                        },
                        child: Center(
                          child: Container(
                            height: 110,
                            width: 110,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xffA8C0FF), Color(0xff3f2b96)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(80),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(80),
                              child: Image.asset("assets/images/splash2.png"),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 25),
              // PageView with images
              SizedBox(
                height: 160,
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
              const SizedBox(height: 25),

              // Login Form Card
              AnimatedContainer(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeInOut,
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Glowing Gradient Dropdown
                    Container(
                      height: 55,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color.fromARGB(255, 92, 134, 238),
                            Color(0xff3f2b96),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(40),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black45,
                            blurRadius: 12,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedRole,
                          dropdownColor: Color.fromARGB(255, 194, 189, 212),
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            color: Colors.white,
                            size: 26,
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: "Customer",
                              child: Padding(
                                padding: EdgeInsets.only(left: 35.0),
                                child: Text(
                                  "Customer",
                                  style: GoogleFonts.poppins(
                                    textStyle: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            DropdownMenuItem(
                              value: "Admin",
                              child: Padding(
                                padding: EdgeInsets.only(left: 35.0),
                                child: Text(
                                  "Admin",
                                  style: GoogleFonts.poppins(
                                    textStyle: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            DropdownMenuItem(
                              value: "StoreOwnerAdmin",
                              child: Padding(
                                padding: EdgeInsets.only(left: 35.0),
                                child: Text(
                                  "Store Owner Admin",
                                  style: GoogleFonts.poppins(
                                    textStyle: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          onChanged: _isLoading
                              ? null
                              : (value) {
                                  // 🚀 Disable during loading
                                  if (value != null) {
                                    setState(() => _selectedRole = value);
                                    _navigateToRole(value);
                                  }
                                },
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: emailController,
                      enabled: !_isLoading, // 🚀 Disable input during loading
                      decoration: InputDecoration(
                        hintText: "Enter your email",
                        labelText: "Email",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: _isLoading
                            ? Colors.grey[200]
                            : Colors.white.withValues(alpha: 0.9),
                        prefixIcon: Icon(
                          Icons.email,
                          color: _isLoading
                              ? Colors.grey
                              : null, // 🚀 Grey out icon when loading
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      obscureText: true,
                      controller: passwordController,
                      enabled: !_isLoading, // 🚀 Disable input during loading
                      decoration: InputDecoration(
                        hintText: "Enter your password",
                        labelText: "Password",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: _isLoading
                            ? Colors.grey[200]
                            : Colors.white.withValues(alpha: 0.9),
                        prefixIcon: Icon(
                          Icons.lock,
                          color: _isLoading
                              ? Colors.grey
                              : null, // 🚀 Grey out icon when loading
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    // 🚀 Enhanced Sign In Button with Loading
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : _signIn, // 🚀 Disable when loading
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isLoading
                              ? Colors.grey[400]
                              : const Color(0xff3f2b96),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? Row(
                                // 🚀 Show loading indicator
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white.withValues(alpha: 0.8),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    "Signing In...",
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      color: Colors.white.withValues(
                                        alpha: 0.8,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                // 🚀 Normal text
                                "Sign In",
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Account / Forgot Password links
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: _isLoading
                          ? null
                          : () {
                              // 🚀 Disable during loading
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => StoreOwnerSignUp(),
                                ),
                              );
                            },
                      child: Text(
                        "Don't have an account",
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: _isLoading
                              ? Colors.white.withValues(alpha: 0.4)
                              : Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "|",
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 5),
                    GestureDetector(
                      onTap: _isLoading
                          ? null
                          : () {
                              // 🚀 Disable during loading
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      StoreOwnerForgotPassword(),
                                ),
                              );
                            },
                      child: Text(
                        "Forgot Password",
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: _isLoading
                              ? Colors.white.withValues(alpha: 0.4)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              // Terms & Privacy Text
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                    children: [
                      const TextSpan(text: "By signing in "),
                      TextSpan(
                        text: "LookSmart",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent,
                        ),
                      ),
                      const TextSpan(text: ", you agree to our "),
                      TextSpan(
                        text: "Terms",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent,
                        ),
                      ),
                      const TextSpan(text: " and "),
                      TextSpan(
                        text: "Privacy Policy",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // 🚀 Enhanced Sign In Method with Loading State
  Future<void> _signIn() async {
    // 🚀 Start loading
    setState(() {
      _isLoading = true;
    });

    final authService = AuthService();
    try {
      final user = await authService.signInWithEmail(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
        role: "storeowner",
      );

      if (user != null) {
        // Show success
        if (!mounted) return;

        CustomSnackbar().showCustomSnacker(
          context,
          "Store Login Successful", // 🚀 Add success emoji
          bgColor: Colors.green,
        );

        // Navigate to home
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => ShopBottomNavBar()),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      CustomSnackbar().showCustomSnacker(
        context,
        error.message ?? "Login failed",
        bgColor: Colors.red,
      );
    } catch (e) {
      if (!mounted) return;

      CustomSnackbar().showCustomSnacker(
        context,
        e.toString(),
        bgColor: Colors.red,
      );
    } finally {
      // 🚀 Stop loading
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
