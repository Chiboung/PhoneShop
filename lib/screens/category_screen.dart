import 'dart:ui'; // Required for ImageFilter.blur
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';

class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key});

  final List<Map<String, dynamic>> _categories = const [
    {'name': 'iPhone', 'icon': Icons.phone_iphone},
    {'name': 'Oppo', 'icon': Icons.smartphone},
    {'name': 'Vivo', 'icon': Icons.mobile_friendly},
    {'name': 'Huawei', 'icon': Icons.phone_android},
    {'name': 'Xiaomi', 'icon': Icons.devices_other},
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        // Dynamic colors adapting to global Dark Mode settings
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.cobgColor;
        final cardColor = isDarkMode ? AppColors.darkCard.withOpacity(0.8) : AppColors.white.withOpacity(0.85);
        final borderColor = isDarkMode ? Colors.grey[800]! : AppColors.white;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final iconColor = isDarkMode ? AppColors.bgColor : AppColors.bgColor;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            title: Text('Categories', style: TextStyle(color: textColor)),
            backgroundColor: backgroundColor,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
          ),
          body: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.3,
            ),
            itemCount: _categories.length,
            itemBuilder: (context, index) {
              final category = _categories[index];
              return ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), // Frosted blur effect
                  child: Container(
                    decoration: BoxDecoration(
                      color: cardColor, // Adaptive semi-transparent glass background
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: borderColor, // Adaptive border for definition
                        width: 1.5,
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          // Navigate ឬ Filter តាម Category
                        },
                        borderRadius: BorderRadius.circular(15),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(category['icon'], size: 40, color: iconColor),
                            const SizedBox(height: 8),
                            Text(
                              category['name'],
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: textColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}