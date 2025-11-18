import 'dart:async';
import 'dart:developer';
import 'package:advisor_app/Auth_Services/auth_services.dart';
import 'package:advisor_app/custom_widget/custom_snackbar.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Cutomer)/sign_in_withemailpass.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Store_Owner)/storeowner_sign_in_withemailpass.dart';
import 'package:advisor_app/view/Admin/admindashboardscreen.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:google_fonts/google_fonts.dart';

class AdminLoginScreenwithEmail extends StatefulWidget {
  const AdminLoginScreenwithEmail({super.key});

  @override
  State<AdminLoginScreenwithEmail> createState() =>
      _AdminLoginScreenwithEmailState();
}

class _AdminLoginScreenwithEmailState extends State<AdminLoginScreenwithEmail>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  late AnimationController _logoController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  Timer? _autoSlideTimer; //  Make timer nullable

  String _selectedRole = "Admin";

  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();

  //  Add loading state
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    // Logo fade + slide-up intro
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _logoController, curve: Curves.easeOut));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _logoController, curve: Curves.easeOut));

    _logoController.forward();

    // 🚀 Auto-slide PageView with proper timer management
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_pageController.hasClients && mounted) {
        // 🚀 Add mounted check
        int nextPage = (_pageController.page?.round() ?? 0) + 1;
        nextPage = nextPage % 3;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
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

  Future<void> _navigateWithFade(Widget targetPage) async {
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => targetPage,
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
      (route) => false,
    );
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
    // final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff0F2027), Color(0xff2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 100),

              // Logo Fade + Slide
              SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Center(
                    child: Column(
                      children: [
                        Container(
                          height: 110,
                          width: 110,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xffA8C0FF), Color(0xff3f2b96)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(80),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 12,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(80),
                            child: Image.asset("assets/images/splash2.png"),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Your AI Style Partner",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 125),

              // Login Form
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
                    // Role Dropdown
                    Container(
                      height: 55,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xffA8C0FF), Color(0xff3f2b96)],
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
                          dropdownColor: Colors.white,
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            color: Colors.white,
                            size: 26,
                          ),
                          style: GoogleFonts.poppins(
                            textStyle: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: Colors.black,
                            ),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: "Customer",
                              child: Text("Customer"),
                            ),
                            DropdownMenuItem(
                              value: "Admin",
                              child: Text(
                                "Admin",
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                            DropdownMenuItem(
                              value: "StoreOwnerAdmin",
                              child: Text("Store Owner Admin"),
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

                    // Email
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

                    // Password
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
              SizedBox(height: 20),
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
        role: "admin",
      );
      if (user != null && context.mounted) {
        if (!mounted) return;
        CustomSnackbar().showCustomSnacker(
          context,
          "Admin Login Successful! 🎉", // 🚀 Add success emoji
          bgColor: Colors.green,
        );
        _navigateWithFade(AdminDashboardScreen());
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      CustomSnackbar().showCustomSnacker(
        context,
        error.message ?? "Login failed",
        bgColor: Colors.red,
      );
      log("Login Error: ${error.code} - ${error.message}");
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
