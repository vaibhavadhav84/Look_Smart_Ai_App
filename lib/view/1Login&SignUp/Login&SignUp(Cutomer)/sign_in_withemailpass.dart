import 'dart:async';
import 'package:advisor_app/Auth_Services/auth_services.dart';
import 'package:advisor_app/custom_widget/custom_snackbar.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Admin)/admin_sign_in_withemailpass.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Cutomer)/forgotpassword.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Cutomer)/sign_up_screen.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Store_Owner)/storeowner_sign_in_withemailpass.dart';
import 'package:advisor_app/view/home_page_screen.dart';
import 'package:advisor_app/view/Customer/Skip_screens/skip_pages_integrate/checkusage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class LoginScreenMainPagewithEmail extends StatefulWidget {
  const LoginScreenMainPagewithEmail({super.key});

  @override
  State<LoginScreenMainPagewithEmail> createState() =>
      _LoginScreenMainPagewithEmailState();
}

class _LoginScreenMainPagewithEmailState
    extends State<LoginScreenMainPagewithEmail>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late AnimationController _logoController;
  late Animation<double> _logoAnimation;
  Timer? _autoSlideTimer; // 🚀 Make timer nullable

  String _selectedRole = "Customer";
  TextEditingController emailController = TextEditingController();
  TextEditingController passwordController = TextEditingController();

  // 🚀 Add loading state
  bool _isLoading = false;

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

    // 🚀 Auto-slide PageView with proper timer management
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 3), (Timer timer) {
      if (_pageController.hasClients && mounted) {
        // 🚀 Add mounted check
        int nextPage = (_pageController.page?.round() ?? 0) + 1;
        if (nextPage >= 3) nextPage = 0;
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
            colors: [Color(0xFF141E30), Color(0xFF243B55)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 50),

              // Floating logo
              AnimatedBuilder(
                animation: _logoAnimation,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(0, _logoAnimation.value),
                    child: child,
                  );
                },
                child: Container(
                  height: 110,
                  width: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black45,
                        blurRadius: 18,
                        spreadRadius: 3,
                        offset: Offset(0, 8),
                      ),
                    ],
                    gradient: const LinearGradient(
                      colors: [Color(0xFFA8C0FF), Color(0xFF3f2b96)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset("assets/images/splash2.png"),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // Animated product showcase
              SizedBox(
                height: 260,
                width: screenWidth,
                child: PageView(
                  controller: _pageController,
                  children: [
                    Image.asset("assets/images/shoesimage.png"),
                    Image.asset("assets/images/shirt1.png"),
                    Image.asset("assets/images/watchimage.png"),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              SmoothPageIndicator(
                controller: _pageController,
                count: 3,
                effect: const ExpandingDotsEffect(
                  activeDotColor: Colors.white,
                  dotColor: Colors.grey,
                  dotHeight: 10,
                  dotWidth: 10,
                  expansionFactor: 3,
                  spacing: 8,
                ),
              ),

              const SizedBox(height: 25),

              // Glassmorphism Login Card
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
                    // Role dropdown
                    Container(
                      height: 55,
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFA8C0FF), Color(0xFF3f2b96)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedRole,
                          dropdownColor: Colors.white,
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            color: Colors.white,
                          ),
                          style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: "Customer",
                              child: Text(
                                "Customer",
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                            DropdownMenuItem(
                              value: "Admin",
                              child: Text("Admin"),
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

                    // Email field
                    _buildInputField(
                      controller: emailController,
                      icon: Icons.email,
                      hint: "Enter your email",
                      label: "Email",
                    ),
                    const SizedBox(height: 20),

                    // Password field
                    _buildInputField(
                      controller: passwordController,
                      icon: Icons.lock,
                      hint: "Enter your password",
                      label: "Password",
                      obscureText: true,
                    ),

                    const SizedBox(height: 25),

                    //  Enhanced Sign In Button with Loading
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : _signIn, //  Disable when loading
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isLoading
                              ? Colors.grey[400]
                              : const Color(0xFF3f2b96),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? Row(
                                //  Show loading indicator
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
                                //  Normal text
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

              const SizedBox(height: 25),

              // Sign Up / Forgot Password
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _linkText("Don't have an account?", () {
                    if (!_isLoading) {
                      // Disable during loading
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => LoginNewAccountwithEmail(),
                        ),
                      );
                    }
                  }),
                  const SizedBox(width: 10),

                  Text(
                    "|",
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 10),

                  _linkText("Forgot Password?", () {
                    if (!_isLoading) {
                      // 🚀 Disable during loading
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ForgotPasswordwithEmail(),
                        ),
                      );
                    }
                  }),
                ],
              ),

              const SizedBox(height: 25),

              const SizedBox(height: 30),

              // Terms and Privacy
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                    children: const [
                      TextSpan(text: "By signing in, you agree to our "),
                      TextSpan(
                        text: "Terms of Service ",
                        style: TextStyle(
                          color: Colors.blueAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextSpan(text: "and "),
                      TextSpan(
                        text: "Privacy Policy",
                        style: TextStyle(
                          color: Colors.blueAccent,
                          fontWeight: FontWeight.bold,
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

  Widget _buildInputField({
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    required String label,
    bool obscureText = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        enabled: !_isLoading, // Disable input fields during loading
        decoration: InputDecoration(
          hintText: hint,
          labelText: label,
          prefixIcon: Icon(
            icon,
            color: _isLoading
                ? Colors.grey
                : null, // 🚀 Grey out icons when loading
          ),
          filled: true,
          fillColor: _isLoading
              ? Colors.grey[200]
              : Colors.white.withValues(alpha: 0.9),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _linkText(String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 14,
          color: _isLoading
              ? Colors.white.withValues(
                  alpha: 0.4,
                ) // 🚀 Grey out links when loading
              : Colors.white,
        ),
      ),
    );
  }

  // 🚀 Enhanced Sign In with Loading State
  Future<void> _signIn() async {
    // Start loading
    setState(() {
      _isLoading = true;
    });

    final authService = AuthService();
    try {
      final user = await authService.signInWithEmail(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
        role: "customer",
      );

      if (user != null) {
        if (!context.mounted) return;
        if (!mounted) return;

        CustomSnackbar().showCustomSnacker(
          context,
          "Login Successful", // Add success emoji
          bgColor: Colors.green,
        );

        bool isNew = await authService.isNewUser();
        if (!mounted) return;
        emailController.clear();
        passwordController.clear();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) =>
                isNew ? const CheckUserPage() : const HomePageScreen(),
          ),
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
      //  Stop loading
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
