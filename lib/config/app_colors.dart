import 'package:flutter/material.dart';

class AppColors {
  static const bgColor = Colors.lightBlue;
  static const bottombgColor = Color.fromARGB(154, 3, 168, 244);
  static const cobgColor = Color.fromARGB(146, 239, 238, 238);
  static const black = Colors.black;
  static const textcolor = Colors.white;
  static const btntext = Colors.white;
  static const cardcolor = Colors.white;
  static const bgmain = Color(0xFFE4E4E4);
  static const white = Colors.white;
  static const red = Colors.red;
  
  // Dark Mode Custom Colors
  static const darkBg = Color(0xFF121212);
  static const darkCard = Color(0xFF1E1E1E);
  static const darkText = Colors.white;
}

// Global Notifier to control Dark Mode app-wide
final ValueNotifier<bool> appDarkModeNotifier = ValueNotifier<bool>(false);