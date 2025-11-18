import 'dart:async';
import 'package:advisor_app/Auth_Services/auth_services.dart';
import 'package:advisor_app/custom_widget/custom_snackbar.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Cutomer)/sign_in_withemailpass.dart';
import 'package:advisor_app/view/Customer/Skip_screens/skip_pages_integrate/onboarding_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:google_fonts/google_fonts.dart';

class LoginNewAccountwithEmail extends StatefulWidget {
  const LoginNewAccountwithEmail({super.key});

  @override
  State<LoginNewAccountwithEmail> createState() =>
      _LoginNewAccountwithEmailState();
}

class _LoginNewAccountwithEmailState extends State<LoginNewAccountwithEmail>
    with SingleTickerProviderStateMixin {
  late AnimationController _logoController;
  late Animation<double> _logoAnimation;
  final PageController _pageController = PageController();

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _logoAnimation = Tween<double>(begin: 0, end: 15).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );

    Timer.periodic(const Duration(seconds: 3), (Timer timer) {
      if (_pageController.hasClients) {
        int nextPage = (_pageController.page?.round() ?? 0) + 1;
        if (nextPage >= 3) nextPage = 0;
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
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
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
            const SizedBox(height: 40),
            _buildFloatingLogo(),
            const SizedBox(height: 10),
            // _buildPageViewSlider(screenWidth),
            const SizedBox(height: 20),
            _buildRegisterForm(screenWidth),
            const SizedBox(height: 20),
            _buildAlreadyAccountLink(),
            const SizedBox(height: 20),
            // _buildGoogleSignInButton(),
            const SizedBox(height: 20),
            _buildTermsAndPrivacy(),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingLogo() {
    return AnimatedBuilder(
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
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(150),
            child: Image.asset("assets/images/splash2.png"),
          ),
        ),
      ),
    );
  }

  Widget _buildRegisterForm(double screenWidth) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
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
          Text(
            "Register",
            style: GoogleFonts.poppins(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 25),

          // Full Name
          _buildTextField(nameController, "Full Name", Icons.person),
          const SizedBox(height: 20),

          // Phone Number
          _buildTextField(phoneController, "Phone Number", Icons.phone),
          const SizedBox(height: 20),

          // Address
          _buildTextField(addressController, "Address", Icons.home),
          const SizedBox(height: 20),
          _buildTextField(emailController, "Email", Icons.email),
          const SizedBox(height: 20),
          _buildTextField(
            passwordController,
            "Password",
            Icons.lock,
            obscureText: true,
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
            onPressed: _signUp,
            child: Text(
              "Sign Up",
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool obscureText = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      decoration: InputDecoration(
        labelText: label,

        hintText: "Enter your $label",

        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.9),
      ),
    );
  }

  Widget _buildAlreadyAccountLink() {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const LoginScreenMainPagewithEmail(),
          ),
        );
      },
      child: Text(
        "Already have an account?",
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Colors.white,
          decoration: TextDecoration.underline,
          decorationThickness: 1.5,
        ),
      ),
    );
  }

  // Widget _buildGoogleSignInButton() {
  //   return GestureDetector(
  //     onTap: () {},
  //     child: Container(
  //       height: 50,
  //       width: 280,
  //       decoration: BoxDecoration(
  //         color: Colors.white,
  //         borderRadius: BorderRadius.circular(40),
  //         boxShadow: const [
  //           BoxShadow(
  //             color: Colors.black12,
  //             blurRadius: 10,
  //             offset: Offset(0, 5),
  //           ),
  //         ],
  //       ),
  //       child: Row(
  //         mainAxisAlignment: MainAxisAlignment.center,
  //         children: [
  //           Image.asset("assets/images/logo/googlelogo.png", height: 28),
  //           const SizedBox(width: 10),
  //           Text(
  //             "Sign in with Google",
  //             style: GoogleFonts.poppins(
  //               fontSize: 17,
  //               fontWeight: FontWeight.w600,
  //               color: const Color(0xff3f2b96),
  //             ),
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  Widget _buildTermsAndPrivacy() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: GoogleFonts.poppins(fontSize: 14, color: Colors.white70),
          children: const [
            TextSpan(text: "By signing up, you agree to our "),
            TextSpan(
              text: "Terms ",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.lightBlueAccent,
              ),
            ),
            TextSpan(text: "and "),
            TextSpan(
              text: "Privacy Policy",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Color.fromARGB(255, 48, 79, 94),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signUp() async {
    final authService = AuthService();
    try {
      final user = await authService.signUpWithEmail(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
        role: 'customer',
        extraFields: {
          'displayName': nameController.text.trim(),
          'phone': phoneController.text.trim(),
          'address': addressController.text.trim(),

          // 'photoUrl': nameController.text.trim(),
        },
      );

      if (user != null) {
        emailController.clear();
        passwordController.clear();
        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const OnboardingPage()),
        );
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;

      CustomSnackbar().showCustomSnacker(
        context,
        error.message ?? "Signup failed",
        bgColor: Colors.red,
      );
    } catch (e) {
      if (!mounted) return;

      CustomSnackbar().showCustomSnacker(
        context,
        e.toString(),
        bgColor: Colors.red,
      );
    }
  }
}
