import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/cards/address_card.dart';

class BuyScreen extends StatefulWidget {
  final Map<String, dynamic>? itemData;
  final List<Map<String, dynamic>>? cartItems;

  const BuyScreen({
    super.key,
    this.itemData,
    this.cartItems,
  }) : assert(itemData != null || cartItems != null, 'Either itemData or cartItems must be provided');

  @override
  State<BuyScreen> createState() => _BuyScreenState();
}

class _BuyScreenState extends State<BuyScreen> {
  int _quantity = 1;
  String? _selectedAddress;
  String? _selectedPaymentMethod;
  bool _isLoading = false;

  final TextEditingController _promoController = TextEditingController();
  
  String _discountType = 'percentage';
  double _discountValue = 0.0;
  
  String? _appliedPromoCode;
  String? _appliedPromoDocId; 
  String? _promoMessage;
  bool _isApplyingPromo = false;

  late final List<Map<String, dynamic>> _itemsToBuy;

  @override
  void initState() {
    super.initState();
    if (widget.cartItems != null && widget.cartItems!.isNotEmpty) {
      _itemsToBuy = widget.cartItems!.map((item) {
        final price = (item['price'] ?? 0).toDouble();
        final discount = (item['discount'] ?? 0).toDouble();
        final finalPrice = discount > 0 ? price - (price * (discount / 100)) : price;
        return {
          ...item,
          'quantity': item['quantity'] ?? 1,
          'finalPrice': finalPrice,
        };
      }).toList();
    } else {
      final item = widget.itemData!;
      final price = (item['price'] ?? 0).toDouble();
      final discount = (item['discount'] ?? 0).toDouble();
      final finalPrice = discount > 0 ? price - (price * (discount / 100)) : price;
      _itemsToBuy = [
        {
          ...item,
          'quantity': _quantity,
          'finalPrice': finalPrice,
        }
      ];
    }
  }

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  double get _subtotalAmount {
    double total = 0;
    for (var item in _itemsToBuy) {
      final double price = (item['finalPrice'] ?? 0).toDouble();
      final int qty = (item['quantity'] ?? 1);
      total += price * qty;
    }
    return total;
  }

  double get _discountAmount {
    if (_discountValue <= 0) return 0.0;
    if (_discountType == 'fixed') {
      return _discountValue > _subtotalAmount ? _subtotalAmount : _discountValue;
    } else {
      return _subtotalAmount * (_discountValue / 100);
    }
  }

  double get _totalAmount {
    return _subtotalAmount - _discountAmount;
  }

  Future<void> _applyPromoCodeByName(String codeToApply) async {
    final code = codeToApply.trim().toUpperCase();
    if (code.isEmpty) return;

    _promoController.text = code;
    final user = FirebaseAuth.instance.currentUser;

    setState(() {
      _isApplyingPromo = true;
      _promoMessage = null;
    });

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('promocodes')
          .where('code', isEqualTo: code)
          .where('active', isEqualTo: true)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        final promoData = doc.data();
        
        final String type = promoData['discountType'] ?? promoData['type'] ?? 'percentage';
        final double val = (promoData['discountValue'] ?? 
                            promoData['discountPercentage'] ?? 
                            promoData['discount'] ?? 
                            0.0).toDouble();
                                    
        final int timesUsed = promoData['timesUsed'] ?? 0;
        final int? maxUses = promoData['maxUses'];
        final int maxUsesPerUser = promoData['maxUsesPerUser'] ?? 1;
        final Timestamp? expiresAt = promoData['expiresAt'];

        if (expiresAt != null) {
          final DateTime expiryDate = expiresAt.toDate();
          if (DateTime.now().isAfter(expiryDate)) {
            setState(() {
              _promoMessage = 'This promo code has expired.';
              _discountValue = 0.0;
              _appliedPromoCode = null;
              _appliedPromoDocId = null;
            });
            return;
          }
        }

        if (maxUses != null && timesUsed >= maxUses) {
          setState(() {
            _promoMessage = 'This promo code has reached its usage limit.';
            _discountValue = 0.0;
            _appliedPromoCode = null;
            _appliedPromoDocId = null;
          });
          return;
        }

        if (user != null) {
          final userUsageDoc = await FirebaseFirestore.instance
              .collection('promocodes')
              .doc(doc.id)
              .collection('usedBy')
              .doc(user.uid)
              .get();

          int userTimesUsed = 0;
          if (userUsageDoc.exists) {
            userTimesUsed = userUsageDoc.data()?['count'] ?? 0;
          }

          if (userTimesUsed >= maxUsesPerUser) {
            setState(() {
              _promoMessage = 'You have already reached the use limit for this promo code ($maxUsesPerUser max).';
              _discountValue = 0.0;
              _appliedPromoCode = null;
              _appliedPromoDocId = null;
            });
            return;
          }
        }

        setState(() {
          _discountType = type;
          _discountValue = val;
          _appliedPromoCode = code;
          _appliedPromoDocId = doc.id;
          
          if (_discountType == 'fixed') {
            _promoMessage = 'Promo code applied successfully! (\$${val.toStringAsFixed(2)} OFF)';
          } else {
            _promoMessage = 'Promo code applied successfully! (${val.toStringAsFixed(0)}% OFF)';
          }
        });
      } else {
        setState(() {
          _promoMessage = 'Invalid or inactive promo code.';
          _discountValue = 0.0;
          _appliedPromoCode = null;
          _appliedPromoDocId = null;
        });
      }
    } catch (e) {
      setState(() {
        _promoMessage = 'Error applying promo code.';
        _discountValue = 0.0;
        _appliedPromoCode = null;
        _appliedPromoDocId = null;
      });
    } finally {
      setState(() {
        _isApplyingPromo = false;
      });
    }
  }

  void _showSelectPromoDialog(BuildContext context, Color cardColor, Color textColor, Color subtitleColor) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to view your redeemed promo codes.')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Redeemed Promo',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: textColor),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
                  builder: (context, userSnapshot) {
                    if (userSnapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: AppColors.bgColor));
                    }

                    if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                      return Center(child: Text('No saved promo codes found.', style: TextStyle(color: subtitleColor)));
                    }

                    final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                    final List<dynamic> redeemedPromos = userData['redeemedPromos'] ?? [];

                    if (redeemedPromos.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Text(
                            'You haven\'t redeemed any promo codes yet.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: subtitleColor),
                          ),
                        ),
                      );
                    }

                    return StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('promocodes')
                          .where(FieldPath.documentId, whereIn: redeemedPromos)
                          .snapshots(),
                      builder: (context, promoSnapshot) {
                        if (promoSnapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator(color: AppColors.bgColor));
                        }

                        if (!promoSnapshot.hasData || promoSnapshot.data!.docs.isEmpty) {
                          return Center(child: Text('No active promo details found.', style: TextStyle(color: subtitleColor)));
                        }

                        final promoDocs = promoSnapshot.data!.docs;

                        return FutureBuilder<List<Widget>>(
                          future: Future.wait(promoDocs.map((promoDoc) async {
                            final promoData = promoDoc.data() as Map<String, dynamic>;
                            final String docId = promoDoc.id;
                            final String code = promoData['code'] ?? '';
                            final String type = promoData['discountType'] ?? 'percentage';
                            final double val = (promoData['discountValue'] ?? promoData['discountPercentage'] ?? 0).toDouble();
                            final String discountLabel = type == 'fixed' ? '\$${val.toStringAsFixed(2)} OFF' : '${val.toStringAsFixed(0)}% OFF';

                            Timestamp? expiresAt = promoData['expiresAt'];
                            if (expiresAt != null && DateTime.now().isAfter(expiresAt.toDate())) {
                              return const SizedBox.shrink(); 
                            }

                            final int timesUsed = promoData['timesUsed'] ?? 0;
                            final int? maxUses = promoData['maxUses'];
                            if (maxUses != null && timesUsed >= maxUses) {
                              return const SizedBox.shrink(); 
                            }

                            final userUsageDoc = await FirebaseFirestore.instance
                                .collection('promocodes')
                                .doc(docId)
                                .collection('usedBy')
                                .doc(user.uid)
                                .get();

                            int userTimesUsed = 0;
                            if (userUsageDoc.exists) {
                              userTimesUsed = userUsageDoc.data()?['count'] ?? 0;
                            }

                            final int maxUsesPerUser = promoData['maxUsesPerUser'] ?? 1;
                            if (userTimesUsed >= maxUsesPerUser) {
                              return const SizedBox.shrink(); 
                            }

                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                                leading: const Icon(
                                  Icons.local_offer,
                                  color: AppColors.bgColor,
                                ),
                                title: Text(
                                  code, 
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold, 
                                    color: textColor,
                                  ),
                                ),
                                subtitle: Text(
                                  discountLabel, 
                                  style: TextStyle(color: subtitleColor, fontSize: 13),
                                ),
                                trailing: ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.bgColor),
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _applyPromoCodeByName(code);
                                  },
                                  child: const Text('Use', style: TextStyle(color: Colors.white)),
                                ),
                              ),
                            );
                          })),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const Center(child: CircularProgressIndicator(color: AppColors.bgColor));
                            }

                            final validTiles = snapshot.data!.where((widget) => widget is! SizedBox).toList();

                            if (validTiles.isEmpty) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Text(
                                    'No available active promo codes found (all used or expired).',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: subtitleColor),
                                  ),
                                ),
                              );
                            }

                            return ListView(
                              shrinkWrap: true,
                              children: validTiles,
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final textColor = isDarkMode ? AppColors.darkText : AppColors.black;
        final subtitleColor = isDarkMode ? Colors.grey[400]! : Colors.grey[600]!;
        final cardColor = isDarkMode ? AppColors.darkCard : AppColors.white;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            title: Text('Checkout', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
            backgroundColor: backgroundColor,
            foregroundColor: Colors.white,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order Summary',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                ),
                const SizedBox(height: 8),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _itemsToBuy.length,
                  itemBuilder: (context, index) {
                    final item = _itemsToBuy[index];
                    final String title = item['name'] ?? item['title'] ?? 'Product Details';
                    final double finalPrice = (item['finalPrice'] ?? 0.0).toDouble();
                    final int currentQty = (item['quantity'] ?? 1);
                    final String imageUrl = item['image'] ?? item['imageUrl'] ?? item['img'] ?? '';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(isDarkMode ? 0.3 : 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: cardColor,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: imageUrl.isNotEmpty
                                  ? (imageUrl.startsWith('http')
                                      ? Image.network(
                                          imageUrl,
                                          fit: BoxFit.contain,
                                          // width: 80,
                                          // height: 80,
                                          errorBuilder: (context, error, stackTrace) => 
                                              const Icon(Icons.broken_image, color: Colors.grey),
                                        )
                                      : Image.asset(
                                          imageUrl,
                                          fit: BoxFit.contain,
                                          // width: 80,
                                          // height: 80,
                                        ))
                                  : const Icon(Icons.shopping_bag_outlined, color: Colors.grey),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '\$${finalPrice.toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.bgColor),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        InkWell(
                                          onTap: () {
                                            setState(() {
                                              if (currentQty > 1) {
                                                _itemsToBuy[index]['quantity'] = currentQty - 1;
                                              } else {
                                                _itemsToBuy.removeAt(index);
                                                if (_itemsToBuy.isEmpty) {
                                                  Navigator.pop(context);
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    const SnackBar(content: Text('Checkout cancelled because all items were removed.')),
                                                  );
                                                }
                                              }
                                            });
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: BoxDecoration(
                                              border: Border.all(color: subtitleColor),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Icon(
                                              currentQty > 1 ? Icons.remove : Icons.delete_outline,
                                              size: 16,
                                              color: currentQty > 1 ? textColor : Colors.red,
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                          child: Text(
                                            '$currentQty',
                                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textColor),
                                          ),
                                        ),
                                        InkWell(
                                          onTap: () {
                                            setState(() {
                                              _itemsToBuy[index]['quantity'] = currentQty + 1;
                                            });
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: BoxDecoration(
                                              border: Border.all(color: subtitleColor),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Icon(Icons.add, size: 16, color: textColor),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '\$${(finalPrice * currentQty).toStringAsFixed(2)}',
                                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textColor),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Promo Code',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                    ),
                    TextButton.icon(
                      onPressed: () => _showSelectPromoDialog(context, cardColor, textColor, subtitleColor),
                      icon: const Icon(Icons.local_offer_outlined, size: 16, color: AppColors.bgColor),
                      label: const Text('Select Promo', style: TextStyle(color: AppColors.bgColor, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promoController,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                          hintText: 'Enter or select promo code',
                          hintStyle: TextStyle(color: subtitleColor),
                          filled: true,
                          fillColor: cardColor,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.bgColor,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: _isApplyingPromo ? null : () => _applyPromoCodeByName(_promoController.text),
                      child: _isApplyingPromo
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Apply', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                if (_promoMessage != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _promoMessage!,
                    style: TextStyle(
                      fontSize: 13,
                      color: _discountValue > 0 ? Colors.green : Colors.red,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  'Shipping Address',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                ),
                const SizedBox(height: 8),
                // FIXED: Query addresses from sub-collection users -> {userId} -> addresses
                StreamBuilder<QuerySnapshot>(
                  stream: user != null
                      ? FirebaseFirestore.instance
                          .collection('users')
                          .doc(user.uid)
                          .collection('addresses')
                          .snapshots()
                      : const Stream.empty(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: AppColors.bgColor));
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      _selectedAddress = null;
                      return Text('No saved addresses found. Please add one.', style: TextStyle(color: subtitleColor));
                    }
                    final addresses = snapshot.data!.docs;
                    
                    // Construct a readable string address for selection value
                    List<Map<String, dynamic>> addressList = addresses.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final fullStr = '${data['street'] ?? ''}, ${data['city'] ?? ''}';
                      return {
                        'id': doc.id,
                        'display': fullStr,
                        'data': data,
                      };
                    }).toList();

                    if (_selectedAddress == null || !addressList.any((addr) => addr['display'] == _selectedAddress)) {
                      _selectedAddress = addressList.first['display'];
                    }

                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedAddress,
                          isExpanded: true,
                          dropdownColor: cardColor,
                          items: addressList.map((addrMap) {
                            final data = addrMap['data'] as Map<String, dynamic>;
                            final displayVal = addrMap['display'] as String;
                            return DropdownMenuItem<String>(
                              value: displayVal,
                              child: Text(
                                '${data['fullName'] ?? 'Address'}: $displayVal',
                                style: TextStyle(color: textColor),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) => setState(() => _selectedAddress = val),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  'Payment Method',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                ),
                const SizedBox(height: 8),
                StreamBuilder<QuerySnapshot>(
                  stream: user != null
                      ? FirebaseFirestore.instance
                          .collection('payment_methods')
                          .where('userId', isEqualTo: user.uid)
                          .snapshots()
                      : const Stream.empty(),
                  builder: (context, snapshot) {
                    List<String> methods = ['Cash on Delivery'];
                    if (snapshot.hasData) {
                      for (var doc in snapshot.data!.docs) {
                        final data = doc.data() as Map<String, dynamic>;
                        final cardNum = data['cardNumber'] ?? data['name'];
                        if (cardNum != null && !methods.contains(cardNum)) {
                          methods.add(cardNum);
                        }
                      }
                    }

                    if (_selectedPaymentMethod == null || !methods.contains(_selectedPaymentMethod)) {
                      _selectedPaymentMethod = methods.first;
                    }

                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedPaymentMethod,
                          isExpanded: true,
                          dropdownColor: cardColor,
                          items: methods.map((method) {
                            return DropdownMenuItem<String>(
                              value: method,
                              child: Text(method, style: TextStyle(color: textColor)),
                            );
                          }).toList(),
                          onChanged: (val) => setState(() => _selectedPaymentMethod = val),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(isDarkMode ? 0.3 : 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Subtotal', style: TextStyle(color: subtitleColor)),
                          Text('\$${_subtotalAmount.toStringAsFixed(2)}', style: TextStyle(color: textColor)),
                        ],
                      ),
                      if (_discountValue > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _discountType == 'fixed' 
                                  ? 'Discount' 
                                  : 'Discount (${_discountValue.toStringAsFixed(0)}%)', 
                              style: const TextStyle(color: Colors.green),
                            ),
                            Text('-\$${_discountAmount.toStringAsFixed(2)}', style: const TextStyle(color: Colors.green)),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Shipping Fee', style: TextStyle(color: subtitleColor)),
                          const Text('Free', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total Amount', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
                          Text(
                            '\$${_totalAmount.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.bgColor),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDarkMode ? 0.3 : 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SafeArea(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.bgColor,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _isLoading ? null : () async {
                  if (_selectedAddress == null || _selectedAddress!.isEmpty) {
                    EasyLoading.showInfo('Please set your shipping address first.');
                    await Future.delayed(const Duration(milliseconds: 1000)); 
                    EasyLoading.dismiss();
                    
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Address Required'),
                        content: const Text('Please set your shipping address before placing an order.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.bgColor),
                            onPressed: () {
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const AddressCard()),
                              );
                            },
                            child: const Text('Set Address', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    );
                    return;
                  }

                  setState(() => _isLoading = true);
                  EasyLoading.show(status: 'Placing order...');

                  try {
                    String phoneNumber = 'N/A';

                    if (_selectedAddress != null && user != null) {
                      final addressQuery = await FirebaseFirestore.instance
                          .collection('users')
                          .doc(user.uid)
                          .collection('addresses')
                          .get();
                          
                      for (var doc in addressQuery.docs) {
                        final data = doc.data();
                        final fullStr = '${data['street'] ?? ''}, ${data['city'] ?? ''}';
                        if (fullStr == _selectedAddress) {
                          phoneNumber = data['phone'] ?? 'N/A';
                          break;
                        }
                      }
                    }

                    if (phoneNumber == 'N/A' && user != null) {
                      final userDoc = await FirebaseFirestore.instance
                          .collection('users')
                          .doc(user.uid)
                          .get();
                          
                      if (userDoc.exists) {
                        final userData = userDoc.data();
                        phoneNumber = userData?['phone'] ?? userData?['phoneNumber'] ?? user.phoneNumber ?? 'N/A';
                      }
                    }

                    double calculatedDiscountAmount = 0.0;
                    double calculatedTotalAmount = _subtotalAmount;

                    await FirebaseFirestore.instance.runTransaction((transaction) async {
                      DocumentSnapshot? promoSnapshot;
                      DocumentReference? userUsageRef;
                      DocumentSnapshot? userUsageSnapshot;

                      if (_appliedPromoDocId != null && user != null) {
                        final promoRef = FirebaseFirestore.instance.collection('promocodes').doc(_appliedPromoDocId);
                        promoSnapshot = await transaction.get(promoRef);

                        userUsageRef = promoRef.collection('usedBy').doc(user.uid);
                        userUsageSnapshot = await transaction.get(userUsageRef);
                      }

                      if (promoSnapshot != null && promoSnapshot.exists) {
                        final promoData = promoSnapshot.data() as Map<String, dynamic>?;
                        final int timesUsed = promoData?['timesUsed'] ?? 0;
                        final int? maxUses = promoData?['maxUses'];
                        final int maxUsesPerUser = promoData?['maxUsesPerUser'] ?? 1;
                        final Timestamp? expiresAt = promoData?['expiresAt'];
                        
                        final String type = promoData?['discountType'] ?? promoData?['type'] ?? 'percentage';
                        final double val = (promoData?['discountValue'] ?? 
                                              promoData?['discountPercentage'] ?? 
                                              promoData?['discount'] ?? 
                                              0.0).toDouble();

                        if (expiresAt != null && DateTime.now().isAfter(expiresAt.toDate())) {
                          throw Exception('The applied promo code has expired.');
                        }
                        if (maxUses != null && timesUsed >= maxUses) {
                          throw Exception('The applied promo code has reached its limit.');
                        }

                        int currentUserUsage = 0;
                        if (userUsageSnapshot != null && userUsageSnapshot.exists) {
                          currentUserUsage = userUsageSnapshot.data() is Map 
                              ? ((userUsageSnapshot.data() as Map<String, dynamic>)['count'] ?? 0) 
                              : 0;
                        }

                        if (currentUserUsage >= maxUsesPerUser) {
                          throw Exception('You have reached the maximum limit for this promo code.');
                        }

                        if (type == 'fixed') {
                          calculatedDiscountAmount = val > _subtotalAmount ? _subtotalAmount : val;
                        } else {
                          calculatedDiscountAmount = _subtotalAmount * (val / 100);
                        }

                        transaction.update(promoSnapshot.reference, {'timesUsed': timesUsed + 1});

                        if (userUsageRef != null) {
                          transaction.set(userUsageRef, {'count': currentUserUsage + 1}, SetOptions(merge: true));
                        }
                      }

                      calculatedTotalAmount = _subtotalAmount - calculatedDiscountAmount;

                      final orderRef = FirebaseFirestore.instance.collection('orders').doc();
                      transaction.set(orderRef, {
                        'userId': user?.uid,
                        'items': _itemsToBuy,
                        'subtotalAmount': _subtotalAmount,
                        'discountAmount': calculatedDiscountAmount,
                        'promoCode': _appliedPromoCode,
                        'totalAmount': calculatedTotalAmount,
                        'shippingAddress': _selectedAddress ?? 'Default Address',
                        'paymentMethod': _selectedPaymentMethod ?? 'Cash on Delivery',
                        'phone': phoneNumber,
                        'status': 'pending',
                        'createdAt': FieldValue.serverTimestamp(),
                      });

                      // FIXED: លុបទំនិញចេញពី Cart តាម Document ID ត្រឹមត្រូវក្នុង Firestore
                      if (widget.cartItems != null && user != null) {
                        for (var item in widget.cartItems!) {
                          final cartDocId = item['cartDocId'] ?? item['id'];
                          if (cartDocId != null) {
                            final cartDocRef = FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.uid)
                                .collection('cart')
                                .doc(cartDocId);
                            transaction.delete(cartDocRef);
                          }
                        }
                      }
                    });

                    if (context.mounted) {
                      EasyLoading.dismiss();
                      EasyLoading.showSuccess('Order placed successfully!');
                      Navigator.pop(context);
                    }
                  } catch (e) {
                    if (context.mounted) {
                      EasyLoading.dismiss();
                      final errorMessage = e.toString().replaceAll('Exception: ', '');
                      EasyLoading.showError('Error: $errorMessage');
                    }
                  } finally {
                    if (mounted) setState(() => _isLoading = false);
                  }
                },
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        'Confirm',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}