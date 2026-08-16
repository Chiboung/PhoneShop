import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/cards/admin_card/chat_screen.dart';
import 'package:project_t1/screens/cards/admin_card/manage_product_card.dart';
import 'package:project_t1/screens/cards/admin_card/order_overview_card.dart';
import 'package:project_t1/screens/cards/admin_card/promocode_screen.dart';
import 'package:project_t1/screens/cards/admin_card/revenus_screen.dart';
import 'package:project_t1/screens/cards/admin_card/user_management_card.dart';

class AdminDashboardCard extends StatelessWidget {
  const AdminDashboardCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final textColor = isDarkMode ? AppColors.darkText : Colors.black87;
        final subtitleColor = isDarkMode ? Colors.grey[400]! : Colors.grey;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            surfaceTintColor: textColor,
            backgroundColor: backgroundColor,
            elevation: 0,
            title: Text(
              'Admin Management',
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            iconTheme: IconThemeData(color: textColor),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dashboard Overview',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                ),
                const SizedBox(height: 12),

                // Grid stats from Firebase Firestore
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.35,
                  children: [
                    // Total Users
                    _buildRealtimeStatCard(
                      collection: 'users',
                      title: 'Total Users',
                      icon: Icons.people_alt_outlined,
                      color: Colors.blue,
                      cardColor: cardColor,
                      textColor: textColor,
                      subtitleColor: subtitleColor,
                      isDarkMode: isDarkMode,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const UserManagementCard(),
                          ),
                        );
                      },
                    ),
                    // Total Products & Stock Management
                    _buildRealtimeStatCard(
                      collection: 'products',
                      title: 'Products',
                      icon: Icons.shopping_bag_outlined,
                      color: Colors.orange,
                      cardColor: cardColor,
                      textColor: textColor,
                      subtitleColor: subtitleColor,
                      isDarkMode: isDarkMode,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ManageProductsCard(),
                          ),
                        );
                      },
                    ),
                    // Total Orders
                    _buildRealtimeStatCard(
                      collection: 'orders',
                      title: 'Total Orders',
                      icon: Icons.receipt_long_outlined,
                      color: Colors.green,
                      cardColor: cardColor,
                      textColor: textColor,
                      subtitleColor: subtitleColor,
                      isDarkMode: isDarkMode,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const OrdersOverviewCard(),
                          ),
                        );
                      },
                    ),
                    // Revenue Card - Tapping opens RevenueScreen
                    _buildRevenueStatCard(
                      context: context,
                      cardColor: cardColor,
                      textColor: textColor,
                      subtitleColor: subtitleColor,
                      isDarkMode: isDarkMode,
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                Text(
                  'Management Tools',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                ),
                const SizedBox(height: 12),

                // Management Tools Action Tiles
                _buildAdminActionTile(
                  icon: Icons.local_offer_outlined,
                  title: 'Promo Codes',
                  subtitle: 'Manage discount codes and promotions',
                  color: Colors.purple,
                  cardColor: cardColor,
                  textColor: textColor,
                  subtitleColor: subtitleColor,
                  isDarkMode: isDarkMode,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PromoCodeScreen(),
                      ),
                    );
                  },
                ),
                _buildAdminActionTile(
                  icon: Icons.chat,
                  title: 'User Contact',
                  subtitle: 'user inbox',
                  color: Colors.blue,
                  cardColor: cardColor,
                  textColor: textColor,
                  subtitleColor: subtitleColor,
                  isDarkMode: isDarkMode,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AdminChatsListScreen(),
                      ),
                    );
                  },
                ),
                
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRealtimeStatCard({
    required String collection,
    required String title,
    required IconData icon,
    required Color color,
    required Color cardColor,
    required Color textColor,
    required Color subtitleColor,
    required bool isDarkMode,
    required VoidCallback onTap,
  }) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snapshot) {
        String value = '0';

        if (snapshot.connectionState == ConnectionState.waiting) {
          value = '...';
        } else if (snapshot.hasData) {
          value = snapshot.data!.docs.length.toString();
        }

        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: _buildStatCardUI(title, value, icon, color, cardColor, subtitleColor, isDarkMode),
        );
      },
    );
  }

  Widget _buildRevenueStatCard({
    required BuildContext context,
    required Color cardColor,
    required Color textColor,
    required Color subtitleColor,
    required bool isDarkMode,
  }) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('orders').snapshots(),
      builder: (context, snapshot) {
        double totalRevenue = 0;

        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            if (data['status'] == 'completed' || data['status'] == 'paid') {
              totalRevenue += (data['totalAmount'] ?? 0).toDouble();
            }
          }
        }

        String value = snapshot.connectionState == ConnectionState.waiting
            ? '...'
            : '\$${totalRevenue.toStringAsFixed(2)}';

        return InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const RevenueScreen(),
              ),
            );
          },
          borderRadius: BorderRadius.circular(10),
          child: _buildStatCardUI(
            'Revenue (Analytics)',
            value,
            Icons.attach_money_outlined,
            const Color(0xFFFF4D6D),
            cardColor,
            subtitleColor,
            isDarkMode,
          ),
        );
      },
    );
  }

  Widget _buildStatCardUI(String title, String value, IconData icon, Color color, Color cardColor, Color subtitleColor, bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.all(12),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: TextStyle(fontSize: 12, color: subtitleColor)),
              Icon(icon, color: color, size: 20),
            ],
          ),
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color cardColor,
    required Color textColor,
    required Color subtitleColor,
    required bool isDarkMode,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.02),
            blurRadius: 4,
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textColor)),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 11, color: subtitleColor)),
        trailing: Icon(Icons.arrow_forward_ios, size: 14, color: subtitleColor),
        onTap: onTap,
      ),
    );
  }
}