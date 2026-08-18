import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:project_t1/config/app_colors.dart';

class OrderDetailScreen extends StatefulWidget {
  final Map<String, dynamic> orderData;
  final String orderId;

  const OrderDetailScreen({
    super.key,
    required this.orderData,
    required this.orderId,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late String _currentStatus;
  
  // State variables for fetched data
  String? _fetchedName;
  String? _fetchedPhone;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.orderData['status'] ?? 'pending';
    _fetchCustomerDetails();
  }

  Future<void> _fetchCustomerDetails() async {
    try {
      final userId = widget.orderData['userId'] ?? widget.orderData['customerId'];
      if (userId != null && userId is String) {
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
        if (userDoc.exists) {
          _fetchedName = userDoc.data()?['displayName'] ?? userDoc.data()?['name'];
        }
      }

      final addressId = widget.orderData['addressId'];
      if (addressId != null && addressId is String) {
        final addressDoc = await FirebaseFirestore.instance.collection('addresses').doc(addressId).get();
        if (addressDoc.exists) {
          _fetchedPhone = addressDoc.data()?['phone'];
        }
      }

      if (_fetchedPhone == null && userId != null && userId is String) {
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
        if (userDoc.exists) {
          _fetchedPhone = userDoc.data()?['phone'] ?? userDoc.data()?['phoneNumber'];
        }
      }
    } catch (e) {
      debugPrint('Error fetching customer details: $e');
    } finally {
      if (mounted) {
        setState(() {});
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

  void _updateOrderStatus(BuildContext context, bool isDarkMode) {
    if (_currentStatus.toLowerCase() == 'cancelled') {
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
                  trailing: _currentStatus == status
                      ? const Icon(Icons.check, color: Colors.green)
                      : null,
                  onTap: () async {
                    await FirebaseFirestore.instance
                        .collection('orders')
                        .doc(widget.orderId)
                        .update({'status': status});
                    
                    setState(() {
                      _currentStatus = status;
                    });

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

        final List items = widget.orderData['items'] ?? [];
        final num rawTotal = widget.orderData['totalPrice'] ?? widget.orderData['totalAmount'] ?? 0;
        final double totalPrice = rawTotal.toDouble();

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

        final String customerName = widget.orderData['customerName'] 
            ?? widget.orderData['displayName'] 
            ?? widget.orderData['name'] 
            ?? _fetchedName 
            ?? 'N/A';

        final String customerPhone = widget.orderData['customerPhone'] 
            ?? widget.orderData['phone'] 
            ?? widget.orderData['phoneNumber'] 
            ?? _fetchedPhone 
            ?? 'N/A';

        final String shippingAddress = widget.orderData['shippingAddress'] 
            ?? widget.orderData['address'] 
            ?? 'N/A';

        final String paymentMethod = widget.orderData['paymentMethod'] ?? 'N/A';
        final bool isCancelled = _currentStatus.toLowerCase() == 'cancelled';

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            title: Text(
              'Order Details',
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            backgroundColor: backgroundColor,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                            style: TextStyle(fontSize: 12, color: subtitleColor),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '#${widget.orderId.length >= 8 ? widget.orderId.substring(0, 8).toUpperCase() : widget.orderId.toUpperCase()}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: () => _updateOrderStatus(context, isDarkMode),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: _getStatusColor(_currentStatus).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _currentStatus.toUpperCase(),
                                style: TextStyle(
                                  color: _getStatusColor(_currentStatus),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.edit,
                                size: 14,
                                color: isCancelled 
                                    ? Colors.grey.withOpacity(0.4) 
                                    : _getStatusColor(_currentStatus),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Customer & Delivery Information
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
                      _buildInfoRow('Customer Name:', customerName, textColor, subtitleColor),
                      const SizedBox(height: 8),
                      _buildInfoRow('Phone Number:', customerPhone, textColor, subtitleColor),
                      const SizedBox(height: 8),
                      _buildInfoRow('Shipping Address:', shippingAddress, textColor, subtitleColor),
                      const SizedBox(height: 8),
                      _buildInfoRow('Payment Method:', paymentMethod, textColor, subtitleColor),
                      const SizedBox(height: 8),
                      _buildInfoRow('Order Date:', formattedDate, textColor, subtitleColor),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Items List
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
                        'Items Ordered (${items.length})',
                        style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 15),
                      ),
                      const Divider(height: 20),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final itemName = item['name'] ?? item['title'] ?? 'Unnamed Item';
                          final itemQty = item['quantity'] ?? item['qty'] ?? 1;
                          final num itemPriceNum = item['price'] ?? item['finalPrice'] ?? 0;
                          final double itemPrice = itemPriceNum.toDouble();
                          final String itemImageUrl = item['image'] ?? item['imageUrl'] ?? '';

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                if (itemImageUrl.isNotEmpty) ...[
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      width: 70,
                                      height: 70,
                                      color: isDarkMode ? AppColors.darkCard : AppColors.white,
                                      child: itemImageUrl.isNotEmpty
                                          ? (itemImageUrl.startsWith('http')
                                              ? Image.network(
                                                  itemImageUrl,
                                                  fit: BoxFit.contain,
                                                  errorBuilder: (context, error, stackTrace) => Container(
                                                    width: 50,
                                                    height: 50,
                                                    color: Colors.grey.withOpacity(0.2),
                                                    child: const Icon(Icons.broken_image, color: Colors.grey, size: 20),
                                                  ),
                                                )
                                              : Image.asset(
                                                  itemImageUrl,
                                                  fit: BoxFit.contain,
                                                  errorBuilder: (context, error, stackTrace) => Container(
                                                    width: 50,
                                                    height: 50,
                                                    color: Colors.grey.withOpacity(0.2),
                                                    child: const Icon(Icons.broken_image, color: Colors.grey, size: 20),
                                                  ),
                                                ))
                                          : Container(
                                              width: 50,
                                              height: 50,
                                              color: Colors.grey.withOpacity(0.2),
                                              child: const Icon(Icons.image_outlined, color: Colors.grey, size: 20),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        itemName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w500,
                                          color: textColor,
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
                                const SizedBox(width: 8),
                                Text(
                                  '\$${(itemPrice * itemQty).toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const Divider(height: 20),

                      // Subtotal & Discount Info (if promoCode exists)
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

                      // Order Total Summary Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Amount',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          Text(
                            '\$${totalPrice.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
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