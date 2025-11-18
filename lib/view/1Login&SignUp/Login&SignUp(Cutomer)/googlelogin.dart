import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Admin)/admin_sign_in_withemailpass.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Cutomer)/sign_in_withemailpass.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Store_Owner)/storeowner_sign_in_withemailpass.dart';

class GoogleLoginScreenMainPage extends StatefulWidget {
  const GoogleLoginScreenMainPage({super.key});

  @override
  State<GoogleLoginScreenMainPage> createState() =>
      _GoogleLoginScreenMainPageState();
}

class _GoogleLoginScreenMainPageState extends State<GoogleLoginScreenMainPage>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late AnimationController _logoController;
  late Animation<double> _logoAnimation;
  Timer? _autoSlideTimer;

  String _selectedRole = "Customer";

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _logoAnimation = Tween<double>(begin: 5, end: 15).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );

    // Auto-slide images
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_pageController.hasClients) {
        int nextPage = (_pageController.page?.round() ?? 0) + 1;
        if (nextPage > 2) nextPage = 0;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _logoController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _navigateToRole(String value) {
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
        content: Text("You’re in $value mode"),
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
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff0F2027), Color(0xff2C5364), Color(0xff203A43)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 40),

                /// Floating Logo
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
                      gradient: const LinearGradient(
                        colors: [Color(0xffA8C0FF), Color(0xff3f2b96)],
                      ),
                      borderRadius: BorderRadius.circular(80),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black38,
                          blurRadius: 15,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(80),
                      child: Image.asset("assets/images/splash2.png"),
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                /// Auto-sliding PageView
                SizedBox(
                  height: 420,
                  width: screenWidth,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: 3,
                    itemBuilder: (context, index) {
                      final images = [
                        "assets/images/image14.png",
                        "assets/images/image13.png",
                        "assets/images/image14.png",
                      ];
                      return AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        child: Image.asset(images[index], key: ValueKey(index)),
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
                    expansionFactor: 3,
                  ),
                ),
                const SizedBox(height: 20),

                /// Role Dropdown
                Container(
                  height: 55,
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xffA8C0FF), Color(0xff3f2b96)],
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
                      dropdownColor: const Color(0xffECEBFF),
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: Colors.white,
                        size: 26,
                      ),
                      style: GoogleFonts.poppins(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: "Customer",
                          child: Center(child: Text("Customer")),
                        ),
                        DropdownMenuItem(
                          value: "Admin",
                          child: Center(child: Text("Admin")),
                        ),
                        DropdownMenuItem(
                          value: "StoreOwnerAdmin",
                          child: Center(child: Text("Store Owner Admin")),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedRole = value);
                          _navigateToRole(value);
                        }
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // /// Google Sign-in Button
                // GestureDetector(
                //   onTap: () {
                //     // Implement Google Sign-in functionality here
                //   },
                //   child: Container(
                //     height: 58,
                //     width: 340,
                //     decoration: BoxDecoration(
                //       color: Colors.white,
                //       borderRadius: BorderRadius.circular(40),
                //       boxShadow: const [
                //         BoxShadow(
                //           color: Colors.black26,
                //           blurRadius: 10,
                //           offset: Offset(0, 5),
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
                // const SizedBox(height: 20),

                /// Email/Password Link
                GestureDetector(
                  onTap: () => _navigateToRole("Customer"),
                  child: Text(
                    "Sign in with Email/Password",
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,

                      decorationThickness: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                /// Terms & Privacy
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 10,
                  ),
                  child: RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        color: Colors.white70,
                      ),
                      children: const [
                        TextSpan(text: "By signing in to "),
                        TextSpan(
                          text: "LookSmart ",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.lightBlueAccent,
                          ),
                        ),
                        TextSpan(text: "you agree to our "),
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
                            color: Colors.lightBlueAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
