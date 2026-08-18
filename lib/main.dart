import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:project_t1/screens/splash_screen.dart';
import 'firebase_options.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await loadThemePreference();

  // 1. Initial Loading Config
  loadingConfig(appDarkModeNotifier.value);

  // 2. Listen to theme changes to refresh Loading Config
  appDarkModeNotifier.addListener(() {
    loadingConfig(appDarkModeNotifier.value);
  });

  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => const MyApp(),
    ),
  );
}

void loadingConfig(bool isDarkMode) {
  EasyLoading.instance
    ..displayDuration = const Duration(milliseconds: 2000)
    ..loadingStyle = EasyLoadingStyle.custom
    ..indicatorType = EasyLoadingIndicatorType.fadingCircle
    ..indicatorSize = 45.0
    ..radius = 10.0
    ..backgroundColor = isDarkMode ? AppColors.darkCard : AppColors.bgColor
    ..indicatorColor = isDarkMode ? Colors.white : AppColors.white
    ..textColor = isDarkMode ? Colors.white : AppColors.textcolor
    ..progressColor = isDarkMode ? Colors.white : AppColors.white
    ..maskColor = isDarkMode ? Colors.black.withOpacity(0.5) : AppColors.bgColor.withOpacity(0.5)
    ..userInteractions = true
    ..dismissOnTap = false;
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 3. Wrap in ValueListenableBuilder so MaterialApp updates on theme change
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          useInheritedMediaQuery: true,
          locale: DevicePreview.locale(context),
          builder: (context, child) {
            child = DevicePreview.appBuilder(context, child!);
            return EasyLoading.init()(context, child);
          },
          // 4. Dynamic Theme Selection
          theme: ThemeData(
            brightness: isDarkMode ? Brightness.dark : Brightness.light,
            appBarTheme: AppBarTheme(
              backgroundColor: isDarkMode ? AppColors.darkBg : AppColors.bgColor,
              elevation: 0,
              titleTextStyle: TextStyle(
                color: isDarkMode ? Colors.white : AppColors.textcolor,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
              iconTheme: IconThemeData(
                color: isDarkMode ? Colors.white : AppColors.textcolor,
              ),
            ),
            scaffoldBackgroundColor: isDarkMode ? AppColors.darkBg : AppColors.bgmain,
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}