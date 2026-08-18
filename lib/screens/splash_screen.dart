import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/login_screen.dart';
import 'package:project_t1/screens/main_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), () {
      _checkUserAndNavigate();
    });
  }

  void _checkUserAndNavigate() {
    User? user = FirebaseAuth.instance.currentUser;

    if (!mounted) return;

    if (user != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final textColor = isDarkMode ? AppColors.bgColor : AppColors.bgColor;
        final loading = const Color.fromARGB(255, 54, 137, 178);

        return Scaffold(
          backgroundColor: backgroundColor,
          body: Center(
            child: Transform.translate(
              offset: const Offset(0, -100), // ទាញវាឡើងលើបន្តិច
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Logo និង Loading
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(
                        'assets/images/logo.png',
                        width: 200,
                        height: 200,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.store,
                          size: 100,
                          color: textColor,
                        ),
                      ),
                      SizedBox(
                        width: 158,
                        height: 158,
                        child: CircularProgressIndicator(
                          color: loading,
                          strokeWidth: 6,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Text(
                    'Phone Shop',
                    style: TextStyle(
                      color: loading,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}