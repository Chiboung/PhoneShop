import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';

class MyorderDetailScreen extends StatefulWidget {
  final String orderId;
  final Map<String, dynamic> orderData;

  const MyorderDetailScreen({
    super.key,
    required this.orderId,
    required this.orderData,
  });

  @override
  State<MyorderDetailScreen> createState() => _MyorderDetailScreenState();
}

class _MyorderDetailScreenState extends State<MyorderDetailScreen> {

  String? _fetchedName;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  // ទាញយកឈ្មោះពី Firestore ប្រសិនបើមិនមានក្នុង orderData
  Future<void> _fetchUserData() async {
    final userId = widget.orderData['userId'] ?? widget.orderData['customerId'];
    if (userId != null && userId is String) {
      try {
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
        if (userDoc.exists && mounted) {
          setState(() {
            _fetchedName = userDoc.data()?['displayName'] ?? userDoc.data()?['name'];
          });
        }
      } catch (e) {
        debugPrint('Error fetching user: $e');
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'paid':
        return Colors.green;
      case 'processing':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.orange;
    }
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

        // Extract order details safely
        final String status = (widget.orderData['status'] ?? 'pending').toString().toLowerCase();
        final String customerName = widget.orderData['customerName'] 
            ?? widget.orderData['displayName'] 
            ?? widget.orderData['name'] 
            ?? _fetchedName 
            ?? 'N/A';

        final String shippingAddress = widget.orderData['shippingAddress'] ?? 'No address provided';
        final String paymentMethod = widget.orderData['paymentMethod'] ?? 'N/A';
        final String phoneNumber = widget.orderData['phone'] ?? widget.orderData['phoneNumber'] ?? 'N/A';
        
        final num rawTotal = widget.orderData['totalPrice'] ?? widget.orderData['totalAmount'] ?? 0;
        final double totalPrice = rawTotal.toDouble();
        final items = widget.orderData['items'] as List<dynamic>? ?? [];

        // Extract promo code details safely
        final String? promoCode = widget.orderData['promoCode'];
        final num? rawDiscount = widget.orderData['discountAmount'] ?? widget.orderData['discount'];
        final double discountAmount = rawDiscount != null ? rawDiscount.toDouble() : 0.0;
        final num? rawSubtotal = widget.orderData['subtotal'] ?? widget.orderData['subTotal'];
        final double subtotal = rawSubtotal != null ? rawSubtotal.toDouble() : totalPrice + discountAmount;

        // Format Date
        String formattedDate = 'N/A';
        if (widget.orderData['createdAt'] != null && widget.orderData['createdAt'] is Timestamp) {
          final DateTime dateTime = (widget.orderData['createdAt'] as Timestamp).toDate();
          formattedDate = '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} '
              '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
        }

        // Action states based on status
        final bool isPending = status == 'pending';
        final bool isCancelled = status == 'cancelled';
        final bool hasBottomAction = isPending || isCancelled;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
            title: Text(
              'Order Details',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Status Card
                Container(
                  padding: const EdgeInsets.all(16),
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Order ID',
                            style: TextStyle(color: subtitleColor, fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.orderId.length >= 8 ? widget.orderId.substring(0, 8).toUpperCase() : widget.orderId.toUpperCase(),
                            style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 14),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Status',
                            style: TextStyle(color: subtitleColor, fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              color: _getStatusColor(status),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Shipping & Contact Information
                Container(
                  padding: const EdgeInsets.all(16),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Delivery Information',
                        style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 15),
                      ),
                      const Divider(height: 20),
                      _buildInfoRow('Full Name:', customerName, textColor, subtitleColor),
                      const SizedBox(height: 8),
                      _buildInfoRow('Phone Number:', phoneNumber, textColor, subtitleColor),
                      const SizedBox(height: 8),
                      _buildInfoRow('Address:', shippingAddress, textColor, subtitleColor),
                      const SizedBox(height: 8),
                      _buildInfoRow('Payment Method:', paymentMethod, textColor, subtitleColor),
                      const SizedBox(height: 8),
                      _buildInfoRow('Order Date:', formattedDate, textColor, subtitleColor),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Items Ordered List with Dynamic Image Sizing
                Container(
                  padding: const EdgeInsets.all(16),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Items Ordered',
                        style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 15),
                      ),
                      const Divider(height: 20),
                      ...items.map((item) {
                        final Map<String, dynamic> itemMap = item as Map<String, dynamic>;
                        final String itemName = itemMap['name'] ?? 'Product';
                        final int itemQty = itemMap['quantity'] ?? 1;
                        final num itemPriceNum = itemMap['price'] ?? itemMap['finalPrice'] ?? 0;
                        final double itemPrice = itemPriceNum.toDouble();
                        
                        final String itemImage = itemMap['image'] ?? itemMap['imageUrl'] ?? '';

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  width: 70,
                                  height: 70,
                                  color: isDarkMode ? AppColors.darkCard : AppColors.white,
                                  child: itemImage.isNotEmpty
                                  ? (itemImage.startsWith('http')
                                      ? Image.network(
                                          itemImage,
                                          fit: BoxFit.contain,
                                          errorBuilder: (context, error, stackTrace) => const SizedBox(
                                            width: 50,
                                            height: 50,
                                            
                                            child: Icon(
                                              Icons.image_not_supported,
                                              size: 20,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        )
                                      : Image.asset(
                                          itemImage,
                                          fit: BoxFit.contain,
                                          errorBuilder: (context, error, stackTrace) => const SizedBox(
                                            width: 50,
                                            height: 50,
                                            child: Icon(
                                              Icons.image_not_supported,
                                              size: 20,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ))
                                      : const SizedBox(
                                          width: 50,
                                          height: 50,
                                          child: Icon(
                                            Icons.shopping_bag_outlined,
                                            size: 20,
                                            color: Colors.grey,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      itemName,
                                      style: TextStyle(
                                        color: textColor,
                                        fontWeight: FontWeight.w500,
                                        fontSize: 13,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Qty: $itemQty',
                                      style: TextStyle(color: subtitleColor, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                '\$${(itemPrice * itemQty).toStringAsFixed(2)}',
                                style: TextStyle(
                                  color: textColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const Divider(height: 20),
                      
                      // Subtotal (if discount exists)
                      if (promoCode != null && promoCode.isNotEmpty) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Subtotal',
                              style: TextStyle(color: subtitleColor, fontSize: 13),
                            ),
                            Text(
                              '\$${subtotal.toStringAsFixed(2)}',
                              style: TextStyle(color: textColor, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Promo Discount',
                                  style: TextStyle(color: subtitleColor, fontSize: 13),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    promoCode.toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '-\$${discountAmount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                      ],

                      // Total Amount Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Amount',
                            style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          Text(
                            '\$${totalPrice.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (hasBottomAction) const SizedBox(height: 80),
              ],
            ),
          ),
          bottomNavigationBar: hasBottomAction
              ? Container(
                  padding: const EdgeInsets.all(16),
                  color: cardColor,
                  child: SafeArea(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () async {
                        if (isPending) {
                          final shouldCancel = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: cardColor,
                              title: Text('Cancel Order', style: TextStyle(color: textColor)),
                              content: Text('Are you sure you want to cancel this order?', style: TextStyle(color: subtitleColor)),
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

                          if (shouldCancel == true) {
                            try {
                              await FirebaseFirestore.instance.collection('orders').doc(widget.orderId).update({
                                'status': 'cancelled',
                              });
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Order cancelled successfully')),
                                );
                                Navigator.pop(context);
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Failed to cancel order: $e')),
                                );
                              }
                            }
                          }
                        } else if (isCancelled) {
                          final shouldDelete = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: cardColor,
                              title: Text('Delete Order', style: TextStyle(color: textColor)),
                              content: Text('Are you sure you want to permanently delete this order?', style: TextStyle(color: subtitleColor)),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            ),
                          );

                          if (shouldDelete == true) {
                            try {
                              await FirebaseFirestore.instance.collection('orders').doc(widget.orderId).delete();
                              if (context.mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Order deleted successfully')),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Failed to delete order: $e')),
                                );
                              }
                            }
                          }
                        }
                      },
                      child: Text(
                        isPending ? 'Cancel Order' : 'Delete Order',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value, Color textColor, Color? subtitleColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(color: subtitleColor, fontSize: 13),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(color: textColor, fontWeight: FontWeight.w500, fontSize: 13),
          ),
        ),
      ],
    );
  }
}