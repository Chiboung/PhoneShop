import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:project_t1/config/app_colors.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _keyForm = GlobalKey<FormState>();
  final txtfullname = TextEditingController();
  final txtemail = TextEditingController();
  final txtpwd = TextEditingController();
  final txtconfirmpwd = TextEditingController();

  bool _isObscurePwd = true;
  bool _isObscureConfirmPwd = true;

  @override
  void dispose() {
    txtfullname.dispose();
    txtemail.dispose();
    txtpwd.dispose();
    txtconfirmpwd.dispose();
    super.dispose();
  }

  Future<void> signUp() async {
    try {
      EasyLoading.show(status: 'Registering...');

      // 1. Create Account in Firebase Auth
      UserCredential userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: txtemail.text.trim(),
        password: txtpwd.text.trim(),
      );

      final user = userCredential.user;

      if (user != null) {
        // 2. Send Email Verification
        try {
          await user.sendEmailVerification();
        } catch (e) {
          debugPrint('Verification email error: $e');
        }

        // 3. Save User profile into Firestore Database
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'displayName': txtfullname.text.trim(),
          'email': txtemail.text.trim(),
          'role': 'customer',
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
          'photoUrl': '',
        });

        EasyLoading.dismiss();
        EasyLoading.showSuccess('Registered user successfully! Please check your email for verification.');
                              
        if (!mounted) return;
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (ex) {
      EasyLoading.dismiss();
      String message = 'Registration failed!';
      if (ex.code == 'email-already-in-use') {
        message = 'This email is already in use!';
      } else if (ex.code == 'weak-password') {
        message = 'The password is too weak!';
      } else if (ex.code == 'invalid-email') {
        message = 'The email address is invalid!';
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
            title: Text('Sign Up User', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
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
                    child: Icon(Icons.person, size: 72, color: isDarkMode ? Colors.white70 : AppColors.white),
                  ),
                  const SizedBox(height: 30),

                  // Full Name
                  TextFormField(
                    controller: txtfullname,
                    style: TextStyle(color: textColor),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Required Full Name!';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      labelStyle: TextStyle(color: subtitleColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5),
                        borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[400]!),
                      ),
                      prefixIcon: Icon(Icons.person, color: subtitleColor),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Email
                  TextFormField(
                    controller: txtemail,
                    style: TextStyle(color: textColor),
                    validator: (value) {
                      final emailRegExp = RegExp(
                        r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                      );

                      if (value == null || value.trim().isEmpty) {
                        return 'Required Email!';
                      }
                      if (!emailRegExp.hasMatch(value.trim())) {
                        return 'Your email is invalid!';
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

                  // Password
                  TextFormField(
                    controller: txtpwd,
                    obscureText: _isObscurePwd,
                    style: TextStyle(color: textColor),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required Password!';
                      }
                      if (value.length < 6) {
                        return 'Password must be at least 6 characters!';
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
                  const SizedBox(height: 20),

                  // Confirm Password
                  TextFormField(
                    controller: txtconfirmpwd,
                    obscureText: _isObscureConfirmPwd,
                    style: TextStyle(color: textColor),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required Confirm Password!';
                      }
                      if (value.length < 6) {
                        return 'Password must be at least 6 characters!';
                      }
                      if (value != txtpwd.text.trim()) {
                        return 'Passwords do not match!';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Confirm Password',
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
                          _isObscureConfirmPwd
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          color: subtitleColor,
                        ),
                        onPressed: () {
                          setState(() {
                            _isObscureConfirmPwd = !_isObscureConfirmPwd;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Button SIGN UP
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
                        signUp();
                      }
                    },
                    child: const Text(
                      'SIGN UP',
                      style: TextStyle(
                        color: AppColors.btntext,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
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