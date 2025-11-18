import 'dart:developer';
import 'package:advisor_app/Auth_Services/auth_services.dart';
import 'package:advisor_app/view/Customer/BottomBar%20Screens/AichatScreen/aichatscreen.dart';
import 'package:advisor_app/view/Customer/BottomBar%20Screens/HomeScreen/main_home_screen.dart';
import 'package:advisor_app/view/Customer/BottomBar%20Screens/AI%20Tools%20Screen/ai_tool_screen.dart';
import 'package:advisor_app/view/Customer/BottomBar%20Screens/OrderScreen/orderscreen.dart';
import 'package:advisor_app/view/Customer/BottomBar%20Screens/ProfileScreen/profile_main_screen.dart';

import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';

class HomePageScreen extends StatefulWidget {
  const HomePageScreen({super.key});

  @override
  State<HomePageScreen> createState() => _HomePageScreenState();
}

class _HomePageScreenState extends State<HomePageScreen>
    with SingleTickerProviderStateMixin {
  GlobalKey bottomNavigationkey = GlobalKey();

  int currentSelectedIndex = 0;
  final AuthService _authService = AuthService();

  String email = "";
  String uid = "";

  late AnimationController _controller;
  late Animation<Color?> _color1;
  late Animation<Color?> _color2;

  @override
  void initState() {
    super.initState();
    _loadUserData();

    // Animated gradient setup
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);

    _color1 = ColorTween(
      begin: const Color(0xff0F2027),
      end: const Color(0xff2C5364),
    ).animate(_controller);

    _color2 = ColorTween(
      begin: const Color(0xff2C5364),
      end: const Color(0xff0F2027),
    ).animate(_controller);
  }

  void _loadUserData() async {
    email = await _authService.getEmail() ?? "";
    uid = await _authService.getUid() ?? "";
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      MainHomeScreen(),
      AiToolScreen(),
      AIChatScreen(), // Center screen
      OrderScreen(),
      ProfileMainScreen(),
    ];

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: Colors.grey[200],
          body: screens[currentSelectedIndex],
          bottomNavigationBar: SafeArea(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_color1.value!, _color2.value!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black,
                    blurRadius: 15,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: CurvedNavigationBar(
                key: bottomNavigationkey,
                index: currentSelectedIndex,
                height: 60,
                backgroundColor: Colors.transparent,
                color: Colors.transparent,
                buttonBackgroundColor: Colors.white,
                animationDuration: const Duration(milliseconds: 400),
                onTap: (value) {
                  log("index:$value");
                  setState(() => currentSelectedIndex = value);
                },
                items: List.generate(5, (index) {
                  final icons = [
                    Icons.home, // 0: Home
                    Icons.extension_rounded, // 1: AI Tools
                    Icons.smart_toy_rounded, // 2: AI Chat (center)
                    Icons.shopping_bag, // 3: Orders
                    Icons.person, // 4: Profile
                  ];
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: currentSelectedIndex == index
                          ? [
                              BoxShadow(
                                color: Colors.white,
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ]
                          : [],
                    ),
                    child: Icon(
                      icons[index],
                      size: 30,
                      color: currentSelectedIndex == index
                          ? Colors.black
                          : Colors.white,
                    ),
                  );
                }),
              ),
            ),
          ),
        );
      },
    );
  }
}
