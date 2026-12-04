import 'package:advisor_app/core/services/auth_service.dart';
import 'package:advisor_app/features/auth/customer/google_login_screen.dart';
import 'package:advisor_app/features/admin/admin_dashboard_screen.dart';
import 'package:advisor_app/features/store_owner/dashboard/store_owner_dashboard_screen.dart';
import 'package:advisor_app/features/customer/home_page_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeIn;
  late Animation<double> _scaleIn;
  late Animation<Offset> _slideUp;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    _fadeIn = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _scaleIn = Tween<double>(
      begin: 0.8,
      end: 1.1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));

    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.6),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();

    Future.delayed(const Duration(milliseconds: 4000), () async {
      await _checkLogin();
    });
  }

  Future<void> _checkLogin() async {
    final authService = AuthService();
    bool loggedIn = await authService.isLoggedIn();

    if (!mounted) return;

    if (!loggedIn) {
      await Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 800),
          pageBuilder: (_, _, _) => const GoogleLoginScreenMainPage(),
          transitionsBuilder: (_, animation, _, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
      return;
    }

    final role = await authService.getRole();

    Widget targetScreen;
    switch (role) {
      case 'admin':
        targetScreen = const AdminDashboardScreen();
        break;
      case 'shopOwner':
        targetScreen = const StoreOwnerAdminDashboard();
        break;
      case 'customer':
        targetScreen = const HomePageScreen();
        break;
      default:
        targetScreen = const GoogleLoginScreenMainPage();
    }
    if (!mounted) return;
    await Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 800),
        pageBuilder: (_, _, _) => targetScreen,
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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
            colors: [Color(0xFF0F2027), Color(0xFF2C5364), Color(0xFF203A43)],
          ),
        ),
        child: FadeTransition(
          opacity: _fadeIn,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: _scaleIn,
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blueAccent,
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Image.asset(
                    "assets/images/splash2.png",
                    width: screenWidth * 0.55,
                  ),
                ),
              ),
              const SizedBox(height: 40),
              SlideTransition(
                position: _slideUp,
                child: Shimmer.fromColors(
                  baseColor: Colors.white,
                  highlightColor: Colors.cyanAccent,
                  child: Text(
                    "Look-Smart",
                    style: GoogleFonts.poppins(
                      textStyle: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              FadeTransition(
                opacity: _fadeIn,
                child: Text(
                  "Your AI Style Partner",
                  style: GoogleFonts.roboto(
                    textStyle: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
