import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/cards/admin_card/order_detail_screen.dart';

class OrdersOverviewCard extends StatefulWidget {
  const OrdersOverviewCard({super.key});

  @override
  State<OrdersOverviewCard> createState() => _OrdersOverviewCardState();
}

class _OrdersOverviewCardState extends State<OrdersOverviewCard> {
  String _selectedFilter = 'All';
  bool _isEditingEnabled = false; // Controls visibility of the edit buttons on cards

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'paid':
        return Colors.green;
      case 'processing':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      case 'all':
        return AppColors.bgColor;
      default:
        return Colors.orange;
    }
  }

  void _updateOrderStatus(BuildContext context, String docId, String currentStatus, bool isDarkMode) {
    // Prevent editing if the order is already cancelled
    if (currentStatus.toLowerCase() == 'cancelled') {
      EasyLoading.showInfo('Cancelled orders cannot be edited.');
      return;
    }

    final dialogBg = isDarkMode ? AppColors.darkCard : Colors.white;
    final textColor = isDarkMode ? Colors.white : Colors.black87;

    showModalBottomSheet(
      context: context,
      backgroundColor: dialogBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final statuses = ['pending', 'processing', 'completed', 'cancelled'];
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Update Order Status',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: textColor,
                  ),
                ),
              ),
              Divider(height: 1, color: isDarkMode ? Colors.grey[700] : Colors.grey[300]),
              ...statuses.map((status) {
                return ListTile(
                  title: Text(
                    status.toUpperCase(),
                    style: TextStyle(color: textColor, fontWeight: FontWeight.w500),
                  ),
                  trailing: currentStatus == status
                      ? const Icon(Icons.check, color: Colors.green)
                      : null,
                  onTap: () async {
                    await FirebaseFirestore.instance
                        .collection('orders')
                        .doc(docId)
                        .update({'status': status});
                    if (context.mounted) Navigator.pop(context);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  // Navigate to OrderDetailScreen
  void _navigateToOrderDetail(BuildContext context, Map<String, dynamic> data, String docId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderDetailScreen(
          orderData: data,
          orderId: docId,
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, int count, Color color, Color defaultTextColor) {
    final bool isSelected = _selectedFilter.toLowerCase() == label.toLowerCase() ||
        (_selectedFilter.toLowerCase() == 'all' && label.toLowerCase() == 'all');

    return InkWell(
      onTap: () {
        setState(() {
          _selectedFilter = label;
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
              label,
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

  @override
  Widget build(BuildContext context) {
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
            title: Text(
              _selectedFilter == 'All' ? 'Orders Overview' : '$_selectedFilter Orders',
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            backgroundColor: backgroundColor,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
            actions: [
              // Toggle Edit Mode Button on Top App Bar
              IconButton(
                icon: Icon(
                  _isEditingEnabled ? Icons.done : Icons.edit,
                  color: _isEditingEnabled ? Colors.green : textColor,
                ),
                tooltip: _isEditingEnabled ? 'Done Editing' : 'Enable Editing',
                onPressed: () {
                  setState(() {
                    _isEditingEnabled = !_isEditingEnabled;
                  });
                },
              ),
            ],
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('orders')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: primaryColor));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Text(
                    'No orders placed yet.',
                    style: TextStyle(color: subtitleColor),
                  ),
                );
              }

              final allOrders = snapshot.data!.docs;

              // Compute counts for status summary card
              int totalCount = allOrders.length;
              int pendingCount = 0;
              int processingCount = 0;
              int completedCount = 0;
              int cancelledCount = 0;

              for (var doc in allOrders) {
                final data = doc.data() as Map<String, dynamic>;
                final status = (data['status'] ?? 'pending').toString().toLowerCase();
                if (status == 'pending') pendingCount++;
                else if (status == 'processing') processingCount++;
                else if (status == 'completed' || status == 'paid') completedCount++;
                else if (status == 'cancelled') cancelledCount++;
              }

              // Filter orders based on the selected tab/summary item
              final orders = allOrders.where((doc) {
                if (_selectedFilter == 'All') return true;
                final data = doc.data() as Map<String, dynamic>;
                final status = (data['status'] ?? 'pending').toString().toLowerCase();
                if (_selectedFilter.toLowerCase() == 'completed') {
                  return status == 'completed' || status == 'paid';
                }
                return status == _selectedFilter.toLowerCase();
              }).toList();

              return Column(
                children: [
                  // Status Summary Bar / Card with clickable filters
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                    color: cardColor,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(child: _buildSummaryItem('All', totalCount, primaryColor, textColor)),
                        Expanded(child: _buildSummaryItem('Pending', pendingCount, Colors.orange, textColor)),
                        Expanded(child: _buildSummaryItem('Processing', processingCount, Colors.blue, textColor)),
                        Expanded(child: _buildSummaryItem('Completed', completedCount, Colors.green, textColor)),
                        Expanded(child: _buildSummaryItem('Cancelled', cancelledCount, Colors.red, textColor)),
                      ],
                    ),
                  ),
                  const Divider(height: 1, thickness: 0.8),
                  
                  // List of Orders
                  Expanded(
                    child: orders.isEmpty
                        ? Center(
                            child: Text(
                              'No orders found for "$_selectedFilter".',
                              style: TextStyle(color: subtitleColor),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: orders.length,
                            itemBuilder: (context, index) {
                              final doc = orders[index];
                              final data = doc.data() as Map<String, dynamic>;
                              final status = data['status'] ?? 'pending';
                              
                              final num rawTotal = data['totalPrice'] ?? data['totalAmount'] ?? 0;
                              final double totalAmount = rawTotal.toDouble();

                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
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
                                child: Material(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => _navigateToOrderDetail(context, data, doc.id),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Order ID: ${doc.id.length >= 8 ? doc.id.substring(0, 8).toUpperCase() : doc.id.toUpperCase()}',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: textColor,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  'Total: \$${totalAmount.toStringAsFixed(2)}',
                                                  style: TextStyle(color: subtitleColor),
                                                ),
                                                const SizedBox(height: 6),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: _getStatusColor(status).withOpacity(0.15),
                                                    borderRadius: BorderRadius.circular(4),
                                                  ),
                                                  child: Text(
                                                    status.toUpperCase(),
                                                    style: TextStyle(
                                                      color: _getStatusColor(status),
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          // Conditionally show edit button on card based on top App Bar state
                                          if (_isEditingEnabled)
                                            IconButton(
                                              icon: Icon(
                                                Icons.edit_note,
                                                color: status.toString().toLowerCase() == 'cancelled'
                                                    ? Colors.grey.withOpacity(0.3)
                                                    : (isDarkMode ? Colors.grey[400] : Colors.grey),
                                              ),
                                              onPressed: () => _updateOrderStatus(context, doc.id, status, isDarkMode),
                                            ),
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
}