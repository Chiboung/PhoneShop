import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/main_screen.dart';

import 'package:project_t1/services/cart_manager.dart';
import 'package:project_t1/screens/buy_screen.dart';

class ItemDetailScreen extends StatelessWidget {
  final Map<String, dynamic> itemData;

  const ItemDetailScreen({
    super.key,
    required this.itemData,
  });

  // Toggle favorite function in Firestore with user context
  Future<void> _toggleFavorite(BuildContext context, String productId) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to manage favorites')),
      );
      return;
    }

    final favoritesRef = FirebaseFirestore.instance.collection('favorites').doc(productId);
    
    try {
      final docSnapshot = await favoritesRef.get();
      if (docSnapshot.exists) {
        await favoritesRef.delete();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Removed from Favorites')),
          );
        }
      } else {
        await favoritesRef.set({
          ...itemData,
          'userId': currentUser.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Added to Favorites!')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating favorites: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final String productId = itemData['id'] ?? itemData['name'] ?? 'default_id';

    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final appBarBgColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final subtitleColor = isDarkMode ? Colors.grey[400]! : Colors.grey[600]!;
        final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;

        final String title = itemData['name'] ?? itemData['title'] ?? 'Product Details';
        final double price = (itemData['price'] ?? 0).toDouble();
        final double discount = (itemData['discount'] ?? 0).toDouble();
        final double finalPrice = discount > 0 ? price - (price * (discount / 100)) : price;
        //final int soldCount = itemData['sold'] ?? itemData['soldCount'] ?? '';
        
        final String imageUrl = itemData['image'] ?? itemData['imageUrl'] ?? '';
        final String text = itemData['text'] ?? 'No description available for this item yet.';

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            leading: IconButton(
            icon: Icon(Icons.arrow_back, color: textColor),
            onPressed: () => Navigator.pop(context), // Goes back 1 screen
            ),
            // title: Text(
            //   title,
            //   style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
            // ),
            title: GestureDetector(
              onTap: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const MainScreen()),
                  (route) => false, // Clears the stack and goes to MainScreen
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
                // Main Product Card Container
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
                      // Product Image Box inside the rounded card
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
                      
                      // Card Body details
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

                            // Price, Discount, Sold Count & Action Buttons row inside the card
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
                                        // Text(
                                        //   '$soldCount sold',
                                        //   style: TextStyle(fontSize: 12, color: subtitleColor),
                                        // ),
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
                                        onPressed: () async {
                                          await cartManager.addToCart(itemData);
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(content: Text('Added to Cart!')),
                                            );
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => BuyScreen(itemData: itemData),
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
                
                // Header for More Items Section
                Text(
                  'You might also like',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                ),
                const SizedBox(height: 12),

                // StreamBuilder to fetch and show other items from Firestore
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
                                        ? Image.network(otherImg, fit: BoxFit.contain, width: double.infinity)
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