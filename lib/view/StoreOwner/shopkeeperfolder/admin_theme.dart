import 'package:flutter/material.dart';

class AdminTheme {
  static const Color primary = Color(0xff2b6ef6); // royal blue
  static const Color accent = Color(0xffffc857); // gold-ish

  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: primary),
    primaryColor: primary,
    scaffoldBackgroundColor: Colors.white,
    // cardTheme intentionally minimal to match SDK expectations
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );
}
