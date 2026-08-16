import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';

class RevenueScreen extends StatelessWidget {
  const RevenueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final textColor = isDarkMode ? AppColors.darkText : Colors.black87;
        final subtitleColor = isDarkMode ? Colors.grey[400]! : Colors.grey;
        const primaryColor = Color(0xFFFF4D6D);

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            title: Text(
              'Revenue Analytics',
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            iconTheme: IconThemeData(color: textColor),
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('orders').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: primaryColor));
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Text(
                    'No revenue records found.',
                    style: TextStyle(color: subtitleColor, fontSize: 16),
                  ),
                );
              }

              final docs = snapshot.data!.docs;
              DateTime now = DateTime.now();

              double totalRev = 0;
              double dayRev = 0;
              double weekRev = 0;
              double monthRev = 0;
              double yearRev = 0;

              List<QueryDocumentSnapshot> paidOrders = [];

              for (var doc in docs) {
                final data = doc.data() as Map<String, dynamic>;
                // Consider orders that are completed or paid
                if (data['status'] == 'completed' || data['status'] == 'paid') {
                  double amount = (data['totalAmount'] ?? 0).toDouble();
                  totalRev += amount;
                  paidOrders.add(doc);

                  Timestamp? timestamp = data['createdAt'] ?? data['orderDate'];
                  if (timestamp != null) {
                    DateTime date = timestamp.toDate();
                    // Today
                    if (date.year == now.year && date.month == now.month && date.day == now.day) {
                      dayRev += amount;
                    }
                    // This Week (last 7 days)
                    if (now.difference(date).inDays <= 7) {
                      weekRev += amount;
                    }
                    // This Month
                    if (date.year == now.year && date.month == now.month) {
                      monthRev += amount;
                    }
                    // This Year
                    if (date.year == now.year) {
                      yearRev += amount;
                    }
                  }
                }
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Total Revenue Banner Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF4D6D), Color(0xFFFF758C)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Total Lifetime Revenue',
                            style: TextStyle(color: Colors.white70, fontSize: 14),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '\$${totalRev.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    Text(
                      'Breakdown Overview',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                    ),
                    const SizedBox(height: 12),

                    // Grid Breakdown Cards (Day, Week, Month, Year)
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.4,
                      children: [
                        _buildBreakdownCard('Today', '\$${dayRev.toStringAsFixed(2)}', Icons.today, Colors.blue, cardColor, textColor, subtitleColor, isDarkMode),
                        _buildBreakdownCard('This Week', '\$${weekRev.toStringAsFixed(2)}', Icons.date_range, Colors.orange, cardColor, textColor, subtitleColor, isDarkMode),
                        _buildBreakdownCard('This Month', '\$${monthRev.toStringAsFixed(2)}', Icons.calendar_month, Colors.purple, cardColor, textColor, subtitleColor, isDarkMode),
                        _buildBreakdownCard('This Year', '\$${yearRev.toStringAsFixed(2)}', Icons.assessment, Colors.green, cardColor, textColor, subtitleColor, isDarkMode),
                      ],
                    ),

                    const SizedBox(height: 24),
                    Text(
                      'Recent Paid Orders',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                    ),
                    const SizedBox(height: 12),

                    // Recent Paid Orders List
                    paidOrders.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Center(
                              child: Text('No paid orders found yet.', style: TextStyle(color: subtitleColor)),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: paidOrders.length > 10 ? 10 : paidOrders.length, // Show up to 10 latest
                            itemBuilder: (context, index) {
                              final orderData = paidOrders[index].data() as Map<String, dynamic>;
                              final String orderId = paidOrders[index].id.substring(0, 8).toUpperCase();
                              final double amount = (orderData['totalAmount'] ?? 0).toDouble();
                              final String customerName = orderData['customerName'] ?? orderData['userName'] ?? 'Customer';
                              Timestamp? ts = orderData['createdAt'] ?? orderData['orderDate'];
                              String dateStr = ts != null
                                  ? '${ts.toDate().year}-${ts.toDate().month.toString().padLeft(2, '0')}-${ts.toDate().day.toString().padLeft(2, '0')}'
                                  : '';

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
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(Icons.check_circle_outline, color: Colors.green),
                                  ),
                                  title: Text(
                                    'Order #$orderId - $customerName',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor),
                                  ),
                                  subtitle: Text(
                                    dateStr,
                                    style: TextStyle(fontSize: 12, color: subtitleColor),
                                  ),
                                  trailing: Text(
                                    '+\$${amount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Colors.green,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildBreakdownCard(
    String title,
    String amount,
    IconData icon,
    Color color,
    Color cardColor,
    Color textColor,
    Color subtitleColor,
    bool isDarkMode,
  ) {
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
            amount,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
          ),
        ],
      ),
    );
  }
}