import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/main_screen.dart';
import 'package:project_t1/screens/signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _keyForm = GlobalKey<FormState>();
  final TextEditingController txtemail = TextEditingController();
  final TextEditingController txtpwd = TextEditingController();

  bool _isObscurePwd = true;

  @override
  void dispose() {
    txtemail.dispose();
    txtpwd.dispose();
    super.dispose();
  }

  Future<void> login() async {
    try {
      EasyLoading.show(status: 'Logging in...');

      // 1. Authenticate with Firebase
      UserCredential userCredential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: txtemail.text.trim(),
        password: txtpwd.text.trim(),
      );

      final users = userCredential.user;

      if (users != null) {
        // Check if email is verified
        if (!users.emailVerified) {
          EasyLoading.dismiss();
          await FirebaseAuth.instance.signOut();
          EasyLoading.showError('Please verify your email address before logging in!');
          return;
        }

        String role = 'customer'; 

        try {
          debugPrint('DEBUG: Before Firestore read, uid=${users.uid}');
          // 2. Fetch Document from Firestore
          DocumentSnapshot userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(users.uid)
              .get();
          debugPrint('DEBUG: After Firestore read, exists=${userDoc.exists}');

          if (userDoc.exists && userDoc.data() != null) {
            final data = userDoc.data() as Map<String, dynamic>;
            if (data.containsKey('role') && data['role'] != null) {
              role = data['role'].toString();
            }
          }
        } catch (e) {
          debugPrint('Firestore Read Error: $e');
        }

        EasyLoading.dismiss();
        EasyLoading.showSuccess('Login successful!');

        if (!mounted) return;

        // 3. Navigate based on Role
        if (role == 'admin') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const MainScreen(),
            ),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const MainScreen()),
          );
        }
      }
    } on FirebaseAuthException catch (ex) {
      EasyLoading.dismiss();
      String message = 'Login failed!';
      if (ex.code == 'user-not-found' ||
          ex.code == 'wrong-password' ||
          ex.code == 'invalid-credential') {
        message = 'Invalid email or password!';
      } else if (ex.code == 'user-disabled') {
        message = 'This account has been disabled!';
      } else if (ex.code == 'invalid-email') {
        message = 'Invalid email format!';
      } else {
        message = ex.message ?? message;
      }
      EasyLoading.showError(message);
    } catch (ex) {
      EasyLoading.dismiss();
      EasyLoading.showError('Error: $ex');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];
        const primaryColor = AppColors.bgColor;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            title: Text('Login User', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
            backgroundColor: backgroundColor,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
          ),
          body: Form(
            key: _keyForm,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 15),
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: isDarkMode ? AppColors.darkCard : primaryColor,
                    child: Icon(
                      Icons.person_pin,
                      size: 72,
                      color: isDarkMode ? Colors.white70 : AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Email Field
                  TextFormField(
                    controller: txtemail,
                    style: TextStyle(color: textColor),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Required Email!';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Email',
                      labelStyle: TextStyle(color: subtitleColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5),
                        borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[400]!),
                      ),
                      prefixIcon: Icon(Icons.email, color: subtitleColor),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Password Field
                  TextFormField(
                    controller: txtpwd,
                    obscureText: _isObscurePwd,
                    style: TextStyle(color: textColor),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required Password!';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Password',
                      labelStyle: TextStyle(color: subtitleColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5),
                        borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[400]!),
                      ),
                      prefixIcon: Icon(Icons.lock, color: subtitleColor),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _isObscurePwd
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          color: subtitleColor,
                        ),
                        onPressed: () {
                          setState(() {
                            _isObscurePwd = !_isObscurePwd;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Login Button
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 60),
                      backgroundColor: primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    onPressed: () {
                      if (_keyForm.currentState!.validate()) {
                        login();
                      }
                    },
                    child: const Text(
                      'LOGIN',
                      style: TextStyle(
                        color: AppColors.btntext,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),

                  // Sign Up Navigation Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Don't have an account?",
                        style: TextStyle(
                          color: subtitleColor,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SignupScreen(),
                            ),
                          );
                        },
                        child: const Text(
                          'Sign Up',
                          style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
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