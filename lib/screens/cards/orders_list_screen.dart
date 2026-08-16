import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/cards/myorder_detail_screen.dart';

class OrdersListScreen extends StatefulWidget {
  final String statusTitle;

  const OrdersListScreen({super.key, required this.statusTitle});

  @override
  State<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends State<OrdersListScreen> {
  late String _selectedFilter;

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.statusTitle;
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'paid':
        return Colors.green;
      case 'processing':
        return Colors.blue;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      case 'all':
      case 'my order':
        return AppColors.bgColor;
      default:
        return AppColors.bgColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];
        const primaryColor = AppColors.bgColor;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
            title: Text(
              _selectedFilter == 'My Order' ? 'All Orders' : _selectedFilter,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
          ),
          body: currentUser == null
              ? Center(
                  child: Text(
                    'Please log in to view orders',
                    style: TextStyle(color: subtitleColor, fontSize: 16),
                  ),
                )
              : StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('orders')
                      .where('userId', isEqualTo: currentUser.uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: primaryColor));
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Text(
                            'Error loading orders: ${snapshot.error}',
                            style: TextStyle(color: subtitleColor),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    final allDocs = snapshot.data?.docs ?? [];

                    // Calculate counts for overview
                    int totalCount = allDocs.length;
                    int pendingCount = 0;
                    int processingCount = 0;
                    int completedCount = 0;
                    int cancelledCount = 0;

                    for (var doc in allDocs) {
                      final data = doc.data() as Map<String, dynamic>;
                      final st = (data['status'] ?? '').toString().toLowerCase();
                      if (st == 'pending') pendingCount++;
                      if (st == 'processing') processingCount++;
                      if (st == 'completed' || st == 'paid') completedCount++;
                      if (st == 'cancelled') cancelledCount++;
                    }

                    // Filter orders based on currently selected overview tab
                    final orders = allDocs.where((doc) {
                      if (_selectedFilter == 'My Order' || _selectedFilter == 'All') {
                        return true;
                      }
                      final data = doc.data() as Map<String, dynamic>;
                      final st = (data['status'] ?? '').toString().toLowerCase();
                      return st == _selectedFilter.toLowerCase();
                    }).toList();

                    // Sort client-side by 'createdAt' timestamp safely
                    orders.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;
                      final aTime = aData['createdAt'] as Timestamp? ?? Timestamp(0, 0);
                      final bTime = bData['createdAt'] as Timestamp? ?? Timestamp(0, 0);
                      return bTime.compareTo(aTime);
                    });

                    return Column(
                      children: [
                        // Cleaner Overview Header Container
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                          color: cardColor,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Expanded(child: _buildOverviewTab('All', totalCount, primaryColor, textColor)),
                              Expanded(child: _buildOverviewTab('Pending', pendingCount, Colors.orange, textColor)),
                              Expanded(child: _buildOverviewTab('Processing', processingCount, Colors.blue, textColor)),
                              Expanded(child: _buildOverviewTab('Completed', completedCount, Colors.green, textColor)),
                              Expanded(child: _buildOverviewTab('Cancelled', cancelledCount, Colors.red, textColor)),
                            ],
                          ),
                        ),
                        const Divider(height: 1, thickness: 0.8),

                        // Orders ListView
                        Expanded(
                          child: orders.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.receipt_long_outlined,
                                        size: 80,
                                        color: isDarkMode ? Colors.grey[600] : Colors.grey[400],
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No orders found for "$_selectedFilter"',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: subtitleColor,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  itemCount: orders.length,
                                  itemBuilder: (context, index) {
                                    final orderDoc = orders[index];
                                    final orderData = orderDoc.data() as Map<String, dynamic>;
                                    final orderId = orderDoc.id;

                                    final num rawTotal = orderData['totalPrice'] ?? orderData['totalAmount'] ?? 0;
                                    final double totalPrice = rawTotal.toDouble();

                                    final items = orderData['items'] as List<dynamic>? ?? [];
                                    final int totalItemCount = items.fold(0, (sum, item) {
                                      final map = item as Map<String, dynamic>;
                                      return sum + (map['quantity'] as int? ?? 1);
                                    });

                                    final String currentOrderStatus = (orderData['status'] ?? '').toString().toLowerCase();
                                    final bool isPending = currentOrderStatus == 'pending';

                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 14),
                                      decoration: BoxDecoration(
                                        color: cardColor,
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(isDarkMode ? 0.25 : 0.04),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        borderRadius: BorderRadius.circular(16),
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(16),
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => MyorderDetailScreen(
                                                  orderId: orderId,
                                                  orderData: orderData,
                                                ),
                                              ),
                                            );
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.all(16),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                // Order ID & Status Header
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        'Order #${orderId.length >= 8 ? orderId.substring(0, 8).toUpperCase() : orderId.toUpperCase()}',
                                                        style: TextStyle(
                                                          fontWeight: FontWeight.bold,
                                                          color: textColor,
                                                          fontSize: 14,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                      decoration: BoxDecoration(
                                                        color: _getStatusColor(currentOrderStatus).withOpacity(0.12),
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: Text(
                                                        currentOrderStatus.toUpperCase(),
                                                        style: TextStyle(
                                                          color: _getStatusColor(currentOrderStatus),
                                                          fontWeight: FontWeight.bold,
                                                          fontSize: 11,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const Padding(
                                                  padding: EdgeInsets.symmetric(vertical: 12),
                                                  child: Divider(height: 1, thickness: 0.8),
                                                ),
                                                
                                                // Items Preview List
                                                ...items.take(2).map((item) {
                                                  final Map<String, dynamic> itemMap = item as Map<String, dynamic>;
                                                  final String itemName = itemMap['name'] ?? 'Product';
                                                  final int itemQty = itemMap['quantity'] ?? 1;
                                                  final num itemPriceNum = itemMap['price'] ?? itemMap['finalPrice'] ?? 0;
                                                  final double itemPrice = itemPriceNum.toDouble();

                                                  return Padding(
                                                    padding: const EdgeInsets.symmetric(vertical: 3),
                                                    child: Row(
                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            '$itemName (x$itemQty)',
                                                            style: TextStyle(color: subtitleColor, fontSize: 13),
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                          ),
                                                        ),
                                                        const SizedBox(width: 8),
                                                        Text(
                                                          '\$${(itemPrice * itemQty).toStringAsFixed(2)}',
                                                          style: TextStyle(color: textColor, fontWeight: FontWeight.w500, fontSize: 13),
                                                        ),
                                                      ],
                                                    ),
                                                  );
                                                }),

                                                if (items.length > 2) ...[
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    '+ ${items.length - 2} more item(s)...',
                                                    style: TextStyle(color: subtitleColor, fontSize: 12, fontStyle: FontStyle.italic),
                                                  ),
                                                ],

                                                const Padding(
                                                  padding: EdgeInsets.symmetric(vertical: 12),
                                                  child: Divider(height: 1, thickness: 0.8),
                                                ),

                                                // Total Summary Footer Row
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                  children: [
                                                    Text(
                                                      'Total ($totalItemCount items):',
                                                      style: TextStyle(
                                                        color: textColor,
                                                        fontWeight: FontWeight.w600,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                    Text(
                                                      '\$${totalPrice.toStringAsFixed(2)}',
                                                      style: const TextStyle(
                                                        color: AppColors.bgColor,
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 16,
                                                      ),
                                                    ),
                                                  ],
                                                ),

                                                // Cancel Order Button (if Pending)
                                                if (isPending) ...[
                                                  const SizedBox(height: 14),
                                                  SizedBox(
                                                    width: double.infinity,
                                                    height: 38,
                                                    child: OutlinedButton(
                                                      style: OutlinedButton.styleFrom(
                                                        foregroundColor: Colors.red,
                                                        side: const BorderSide(color: Colors.red, width: 1),
                                                        shape: RoundedRectangleBorder(
                                                          borderRadius: BorderRadius.circular(8),
                                                        ),
                                                      ),
                                                      onPressed: () async {
                                                        final bool? confirm = await showDialog<bool>(
                                                          context: context,
                                                          builder: (ctx) => AlertDialog(
                                                            title: const Text('Cancel Order'),
                                                            content: const Text('Are you sure you want to cancel this order?'),
                                                            actions: [
                                                              TextButton(
                                                                onPressed: () => Navigator.pop(ctx, false),
                                                                child: const Text('No'),
                                                              ),
                                                              TextButton(
                                                                onPressed: () => Navigator.pop(ctx, true),
                                                                child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
                                                              ),
                                                            ],
                                                          ),
                                                        );

                                                        if (confirm == true) {
                                                          try {
                                                            await FirebaseFirestore.instance
                                                                .collection('orders')
                                                                .doc(orderId)
                                                                .update({'status': 'cancelled'});

                                                            if (context.mounted) {
                                                              ScaffoldMessenger.of(context).showSnackBar(
                                                                const SnackBar(content: Text('Order has been cancelled.')),
                                                              );
                                                            }
                                                          } catch (e) {
                                                            if (context.mounted) {
                                                              ScaffoldMessenger.of(context).showSnackBar(
                                                                SnackBar(content: Text('Failed to cancel order: $e')),
                                                              );
                                                            }
                                                          }
                                                        }
                                                      },
                                                      child: const Text('Cancel Order', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                ),
        );
      },
    );
  }

  Widget _buildOverviewTab(String title, int count, Color color, Color defaultTextColor) {
    final bool isSelected = _selectedFilter.toLowerCase() == title.toLowerCase() ||
        (_selectedFilter.toLowerCase() == 'my order' && title.toLowerCase() == 'all');

    return InkWell(
      onTap: () {
        setState(() {
          _selectedFilter = title;
        });
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? color : defaultTextColor.withOpacity(0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}