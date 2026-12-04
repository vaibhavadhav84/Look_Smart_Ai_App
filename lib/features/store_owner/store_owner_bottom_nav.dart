import 'dart:developer';
import 'dart:io';
import 'package:advisor_app/features/store_owner/dashboard/store_owner_dashboard_screen.dart';
import 'package:advisor_app/features/store_owner/orders/order_history_screen.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ShopBottomNavBar extends StatefulWidget {
  const ShopBottomNavBar({super.key});

  @override
  State<ShopBottomNavBar> createState() => _ShopBottomNavBarState();
}

class _ShopBottomNavBarState extends State<ShopBottomNavBar>
    with SingleTickerProviderStateMixin {
  GlobalKey bottomNavigationkey = GlobalKey();
  int currentSelectedIndex = 0;

  // Image picker (you can still use it for product upload)
  File? selectedImage;
  final ImagePicker _picker = ImagePicker();

  Future<void> pickImageFromGallery() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      setState(() => selectedImage = File(pickedFile.path));
    }
  }

  Future<void> pickImageFromCamera() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.camera,
    );
    if (pickedFile != null) {
      setState(() => selectedImage = File(pickedFile.path));
    }
  }

  late AnimationController _controller;
  late Animation<Color?> _color1;
  late Animation<Color?> _color2;

  @override
  void initState() {
    super.initState();

    // Gradient animation setup (same as customer)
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // All shop owner pages
  final List<Widget> screens = [
    StoreOwnerAdminDashboard(),
    ShopOrderHistoryPage(),
  ];

  @override
  Widget build(BuildContext context) {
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
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 15,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: CurvedNavigationBar(
                key: bottomNavigationkey,
                index: currentSelectedIndex,
                height: 55,
                backgroundColor: Colors.transparent,
                color: Colors.transparent,
                buttonBackgroundColor: Colors.white,
                animationDuration: const Duration(milliseconds: 400),
                onTap: (value) {
                  log("index: $value");
                  setState(() => currentSelectedIndex = value);
                },
                items: List.generate(2, (index) {
                  final icons = [Icons.home, Icons.receipt_long];
                  final labels = ["Home", "Orders"];

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: currentSelectedIndex == index
                          ? [
                              const BoxShadow(
                                color: Colors.white,
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ]
                          : [],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icons[index],
                          size: 28,
                          color: currentSelectedIndex == index
                              ? Colors.black
                              : Colors.white,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          labels[index],
                          style: TextStyle(
                            color: currentSelectedIndex == index
                                ? Colors.black
                                : Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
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
