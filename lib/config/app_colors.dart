import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  
  static const darkBg = Color(0xFF121212);
  static const darkCard = Color(0xFF1E1E1E);
  static const darkText = Colors.white;
}

final ValueNotifier<bool> appDarkModeNotifier = ValueNotifier<bool>(false);

Future<void> loadThemePreference() async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  bool isDark = prefs.getBool('isDarkMode') ?? false;
  appDarkModeNotifier.value = isDark;
}

Future<void> saveThemePreference(bool isDark) async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.setBool('isDarkMode', isDark);
  appDarkModeNotifier.value = isDark;
}