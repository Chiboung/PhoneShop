import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/main_screen.dart';
import 'package:project_t1/services/cart_manager.dart';
import 'package:project_t1/screens/buy_screen.dart';

class ItemDetailScreen extends StatefulWidget {
  final Map<String, dynamic> itemData;

  const ItemDetailScreen({
    super.key,
    required this.itemData,
  });

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  bool _isAddingToCart = false; // អនុញ្ញាតឱ្យទប់ស្កាត់ការចុចជាន់គ្នា (Double Click)

  // មុខងារ Toggle Favorite
  Future<void> _toggleFavorite(BuildContext context, String productId) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      EasyLoading.showInfo('Please log in to manage favorites');
      return;
    }

    final favoritesRef = FirebaseFirestore.instance.collection('favorites').doc(productId);
    
    try {
      final docSnapshot = await favoritesRef.get();
      if (docSnapshot.exists) {
        await favoritesRef.delete();
        EasyLoading.showSuccess('Removed from Favorites');
      } else {
        await favoritesRef.set({
          ...widget.itemData,
          'userId': currentUser.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        EasyLoading.showSuccess('Added to Favorites!');
      }
    } catch (e) {
      EasyLoading.showError('Error updating favorites');
    }
  }

  // មុខងារ Add to Cart រួមទាំងការការពារការចុចពីរដង
  Future<void> _handleAddToCart() async {
    if (_isAddingToCart) return; // បើកំពុងដំណើរការ មិនអនុញ្ញាតឱ្យចុចបន្ថែមទេ

    setState(() {
      _isAddingToCart = true;
    });

    try {
      EasyLoading.show(status: 'Adding...');
      await cartManager.addToCart(widget.itemData);
      EasyLoading.dismiss();
      EasyLoading.showSuccess('Added to Cart!');
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError('Failed to add to cart');
    } finally {
      if (mounted) {
        setState(() {
          _isAddingToCart = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final String productId = widget.itemData['id'] ?? widget.itemData['name'] ?? 'default_id';

    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final appBarBgColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final subtitleColor = isDarkMode ? Colors.grey[400]! : Colors.grey[600]!;
        final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;

        final String title = widget.itemData['name'] ?? widget.itemData['title'] ?? 'Product Details';
        final double price = (widget.itemData['price'] ?? 0).toDouble();
        final double discount = (widget.itemData['discount'] ?? 0).toDouble();
        final double finalPrice = discount > 0 ? price - (price * (discount / 100)) : price;
        
        final String imageUrl = widget.itemData['image'] ?? widget.itemData['imageUrl'] ?? '';
        final String text = widget.itemData['text'] ?? 'No description available for this item yet.';

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: textColor),
              onPressed: () => Navigator.pop(context),
            ),
            title: GestureDetector(
              onTap: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const MainScreen()),
                  (route) => false,
                );
              },
              child: Text(
                title,
                style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            backgroundColor: appBarBgColor,
            foregroundColor: textColor,
            elevation: 0.5,
            actions: [
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('favorites').doc(productId).snapshots(),
                builder: (context, snapshot) {
                  final data = snapshot.data?.data() as Map<String, dynamic>?;
                  final bool isFavorite = snapshot.hasData &&
                      snapshot.data!.exists &&
                      currentUser != null &&
                      data?['userId'] == currentUser.uid;

                  return IconButton(
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? Colors.redAccent : textColor,
                    ),
                    onPressed: () => _toggleFavorite(context, productId),
                  );
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(isDarkMode ? 0.3 : 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                        child: Container(
                          height: 320,
                          width: double.infinity,
                          color: isDarkMode ? Colors.grey[850] : Colors.grey[50],
                          child: imageUrl.isNotEmpty
                              ? (imageUrl.startsWith('http')
                                  ? Image.network(
                                      imageUrl,
                                      fit: BoxFit.contain,
                                      errorBuilder: (context, error, stackTrace) => const Center(
                                        child: Icon(Icons.broken_image, size: 60, color: Colors.grey),
                                      ),
                                    )
                                  : Image.asset(
                                      imageUrl,
                                      fit: BoxFit.contain,
                                      errorBuilder: (context, error, stackTrace) => const Center(
                                        child: Icon(Icons.broken_image, size: 60, color: Colors.grey),
                                      ),
                                    ))
                              : const Center(
                                  child: Icon(Icons.image_outlined, size: 80, color: Colors.grey),
                                ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: textColor),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '\$${finalPrice.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontSize: 22,
                                        color: AppColors.bgColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        if (discount > 0) ...[
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: Colors.pink[50],
                                              borderRadius: BorderRadius.circular(3),
                                            ),
                                            child: Text(
                                              '-${discount.toStringAsFixed(0)}%',
                                              style: const TextStyle(fontSize: 11, color: Colors.pink, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(
                                        color: isDarkMode ? Colors.grey[850] : Colors.black,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: IconButton(
                                        icon: const Icon(Icons.add_shopping_cart, color: Colors.white, size: 22),
                                        // បើកំពុង Add គឺមិនឱ្យចុចបានទេ (Disable ពេល _isAddingToCart == true)
                                        onPressed: _isAddingToCart ? null : _handleAddToCart,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed: _isAddingToCart ? null : () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => BuyScreen(itemData: widget.itemData),
                                          ),
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.bgColor,
                                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        elevation: 0,
                                      ),
                                      child: const Text(
                                        'Buy now',
                                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Divider(color: isDarkMode ? Colors.grey[700] : Colors.grey[200]),
                            const SizedBox(height: 12),
                            Text(
                              'Description',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              text,
                              style: TextStyle(fontSize: 14, color: subtitleColor, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'You might also like',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                ),
                const SizedBox(height: 12),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('products').limit(6).snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Text('No other items found.', style: TextStyle(color: subtitleColor));
                    }

                    final docs = snapshot.data!.docs.where((doc) => doc.id != productId).toList();

                    return GridView.builder(
                      itemCount: docs.length,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.75,
                      ),
                      itemBuilder: (context, index) {
                        final otherItem = docs[index].data() as Map<String, dynamic>;
                        final otherTitle = otherItem['name'] ?? otherItem['title'] ?? 'Product';
                        final double otherPrice = (otherItem['price'] ?? 0).toDouble();
                        final String otherImg = otherItem['image'] ?? otherItem['imageUrl'] ?? '';

                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ItemDetailScreen(itemData: otherItem),
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.04),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                    child: otherImg.isNotEmpty
                                        ? (otherImg.startsWith('http')
                                            ? Image.network(otherImg, fit: BoxFit.contain, width: double.infinity)
                                            : Image.asset(otherImg, fit: BoxFit.contain, width: double.infinity))
                                        : const Center(child: Icon(Icons.image, color: Colors.grey)),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(10.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        otherTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: textColor),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '\$${otherPrice.toStringAsFixed(2)}',
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.bgColor),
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
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}