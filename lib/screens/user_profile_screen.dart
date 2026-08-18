import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/cards/account_security_card.dart';
import 'package:project_t1/screens/cards/address_card.dart';
import 'package:project_t1/screens/cards/admin_dashboard_card.dart';
import 'package:project_t1/screens/cards/favorites_card.dart';
import 'package:project_t1/screens/cards/orders_list_screen.dart';
import 'package:project_t1/screens/cards/payment_card.dart';
import 'package:project_t1/screens/cards/user_contact_screen.dart';
import 'package:project_t1/screens/cards/user_promo_screen.dart';
import 'package:project_t1/screens/login_screen.dart';

class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({super.key});

  // Function សម្រាប់ជ្រើសរើស និង Upload រូបភាព Profile ទៅ Firebase
  Future<void> _pickAndUploadImage(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70, // កាត់បន្ថយទំហំរូបភាពដើម្បី Upload បានលឿន
    );

    if (image == null) return;

    try {
      if (!context.mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator(color: AppColors.bgColor)),
      );

      // Upload រូបភាពទៅកាន់ Firebase Storage
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('user_profiles')
          .child('${user.uid}.jpg');

      await storageRef.putFile(File(image.path));
      final String photoUrl = await storageRef.getDownloadURL();

      // Update URL រូបភាពទៅកាន់ Firestore Document របស់ User
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'photoUrl': photoUrl});

      if (context.mounted) {
        Navigator.pop(context); // បិទ Loading Dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture updated successfully!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // បិទ Loading Dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload image: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        // Dynamic Color Scheme matching your app's global Dark Mode settings
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            title: Text(
              'My Profile',
              style: TextStyle(color: textColor, ),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                icon: Icon(
                  isDarkMode ? Icons.nightlight_round : Icons.wb_sunny,
                  color: textColor,
                ),
                onPressed: () {
                  // ហៅមុខងាររក្សាទុក និងប្តូរ Theme
                  saveThemePreference(!isDarkMode);
                },
              ),
            ],
          ),
          body: StreamBuilder<DocumentSnapshot>(
            stream: currentUser != null
                ? FirebaseFirestore.instance
                    .collection('users')
                    .doc(currentUser.uid)
                    .snapshots()
                : null,
            builder: (context, snapshot) {
              String displayName = 'User';
              String email = currentUser?.email ?? 'No email';
              String photoUrl = '';
              String role = 'user';

              if (snapshot.hasData && snapshot.data!.exists) {
                final data = snapshot.data!.data() as Map<String, dynamic>;
                displayName = data['displayName'] ?? 'User';
                email = data['email'] ?? email;
                photoUrl = data['photoUrl'] ?? '';
                role = data['role'] ?? 'user';
              }

              return SingleChildScrollView(
                child: Column(
                  children: [
                    // Header Profile Card
                    Container(
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () => _pickAndUploadImage(context),
                            child: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 40,
                                  backgroundColor: Colors.white,
                                  child: CircleAvatar(
                                    radius: 37,
                                    backgroundColor: Colors.grey[200],
                                    backgroundImage: photoUrl.isNotEmpty
                                        ? NetworkImage(photoUrl)
                                        : null,
                                    child: photoUrl.isEmpty
                                        ? Icon(
                                            Icons.person,
                                            size: 40,
                                            color: cardColor,
                                          )
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: textColor,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    if (role == 'admin') ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.bgColor,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: const Text(
                                          'ADMIN',
                                          style: TextStyle(
                                            color: Colors.black,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: subtitleColor,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Order & Support Status Shortcuts (Includes Promo Click Action)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatusItem(
                            context,
                            Icons.local_offer,
                            'Promo',
                            subtitleColor,
                            textColor,
                          ),
                          _buildStatusItem(
                            context,
                            Icons.list_alt_outlined,
                            'My Order',
                            subtitleColor,
                            textColor,
                          ),
                          _buildStatusItem(
                            context,
                            Icons.headset_mic_outlined,
                            'Contact Us',
                            subtitleColor,
                            textColor,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Admin Dashboard Tile
                    if (role == 'admin') ...[
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: cardColor.withOpacity(0.6), width: 1),
                        ),
                        child: ListTile(
                          leading: const Icon(Icons.admin_panel_settings, color: AppColors.bgColor),
                          title: const Text(
                            'Admin Dashboard',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.bgColor),
                          ),
                          subtitle: Text(
                            'Manage products, orders & users',
                            style: TextStyle(fontSize: 11, color: subtitleColor),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.bgColor),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const AdminDashboardCard()),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Settings Options List
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _buildOptionTile(
                            Icons.favorite_border,
                            'My Favorites',
                            textColor,
                            subtitleColor,
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const FavoritesCard()),
                            ),
                          ),
                          Divider(height: 1, color: isDarkMode ? Colors.grey[800] : Colors.grey[200]),
                          _buildOptionTile(
                            Icons.location_on_outlined,
                            'Shipping Address',
                            textColor,
                            subtitleColor,
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const AddressCard()),
                            ),
                          ),
                          Divider(height: 1, color: isDarkMode ? Colors.grey[800] : Colors.grey[200]),
                          _buildOptionTile(
                            Icons.payment_outlined,
                            'Payment Methods',
                            textColor,
                            subtitleColor,
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const PaymentCard()),
                            ),
                          ),
                          Divider(height: 1, color: isDarkMode ? Colors.grey[800] : Colors.grey[200]),
                          _buildOptionTile(
                            Icons.security,
                            'Account Security',
                            textColor,
                            subtitleColor,
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const AccountSecurityCard()),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Log Out Button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () async {
                            await FirebaseAuth.instance.signOut();
                            if (context.mounted) {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(builder: (_) => const LoginScreen()),
                                (route) => false,
                              );
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: cardColor,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: BorderSide(color: cardColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            'Log Out',
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildStatusItem(BuildContext context, IconData icon, String label, Color? color, Color textColor) {
    return InkWell(
      onTap: () {
        if (label == 'Promo') {
          // Navigates users to view available Promos / PromoCodeScreen
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const UserPromoScreen()),
          );
        } else if (label == 'Contact Us') {
          Navigator.push(
            context, 
            MaterialPageRoute(builder: (_) => const UserChatScreen()));
        } else if (label == 'My Order') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const OrdersListScreen(statusTitle: 'My Order'),
            ),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OrdersListScreen(statusTitle: label),
            ),
          );
        }
      },
      child: Column(
        children: [
          Icon(icon, color: color ?? Colors.grey[700], size: 24),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(fontSize: 10, color: textColor),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile(IconData icon, String title, Color textColor, Color? subtitleColor, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: textColor),
      title: Text(title, style: TextStyle(fontSize: 14, color: textColor, fontWeight: FontWeight.w500)),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 14,
        color: subtitleColor ?? Colors.grey,
      ),
      onTap: onTap,
    );
  }
}