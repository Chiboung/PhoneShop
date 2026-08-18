import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/services/cart_manager.dart';
import 'package:project_t1/screens/item_detail_screen.dart'; // 1. Import ទំព័រ ItemDetailScreen

class FavoritesCard extends StatelessWidget {
  const FavoritesCard({super.key});

  Future<void> _removeFavorite(BuildContext context, String productId) async {
    try {
      await FirebaseFirestore.instance.collection('favorites').doc(productId).delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Removed from Favorites')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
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
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];
        const primaryColor = AppColors.bgColor;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            title: Text(
              'My Favorites',
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            backgroundColor: backgroundColor,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
          ),
          body: currentUser == null
              ? Center(
                  child: Text(
                    'Please log in to view favorites',
                    style: TextStyle(color: subtitleColor, fontSize: 16),
                  ),
                )
              : StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('favorites')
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
                            'Error loading favorites: ${snapshot.error}',
                            style: TextStyle(color: subtitleColor),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.favorite_border,
                              size: 80,
                              color: isDarkMode ? Colors.grey[600] : Colors.grey[400],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No favorite items yet',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: subtitleColor,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final favorites = snapshot.data!.docs.toList();

                    // Sort items in-memory by 'createdAt' descending (newest first)
                    favorites.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;
                      final aTime = aData['createdAt'] as Timestamp?;
                      final bTime = bData['createdAt'] as Timestamp?;
                      if (aTime == null || bTime == null) return 0;
                      return bTime.compareTo(aTime);
                    });

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: favorites.length,
                      itemBuilder: (context, index) {
                        final doc = favorites[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final productId = doc.id;

                        final String name = data['name'] ?? data['title'] ?? 'No Name';
                        final double price = (data['price'] ?? 0).toDouble();
                        final double discount = (data['discount'] ?? 0).toDouble();
                        final double finalPrice = discount > 0 ? price - (price * (discount / 100)) : price;
                        final String imagePath = data['image'] ?? data['imageUrl'] ?? '';

                        // 2. ប្រើ Dismissible ដើម្បីអូសឆ្វេង (Swipe Left) ដើម្បីលុប
                        return Dismissible(
                          key: Key(productId),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.delete_outline,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (direction) {
                            _removeFavorite(context, productId);
                          },
                          // 3. ប្រើ GestureDetector ដើម្បីចុចចូលទៅកាន់ ItemDetailScreen
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ItemDetailScreen(itemData: data),
                                ),
                              );
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.04),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  // 4. កំណត់ទំហំរូបភាពថេរ 80x80 និងប្រើ BoxFit.contain
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: SizedBox(
                                      width: 80,
                                      height: 80,
                                      child: imagePath.isNotEmpty
                                          ? (imagePath.startsWith('http')
                                              ? Image.network(imagePath, fit: BoxFit.contain)
                                              : Image.asset(
                                                  imagePath,
                                                  fit: BoxFit.contain,
                                                  errorBuilder: (_, __, ___) => Container(
                                                    color: Colors.grey[200],
                                                    child: const Icon(Icons.image_not_supported, color: Colors.grey),
                                                  ),
                                                ))
                                          : Container(
                                              color: Colors.grey[200],
                                              child: const Icon(Icons.image, color: Colors.grey),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // Details
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          name,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: textColor,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Text(
                                              '\$${finalPrice.toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: primaryColor,
                                              ),
                                            ),
                                            if (discount > 0) ...[
                                              const SizedBox(width: 6),
                                              Text(
                                                '\$${price.toStringAsFixed(2)}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: subtitleColor,
                                                  decoration: TextDecoration.lineThrough,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Add to Cart Button (នៅคงទុកប៊ូតុង Add to Cart ដដែល តែបានលុបប៊ូតុង Delete ចោល)
                                  IconButton(
                                    icon: const Icon(Icons.shopping_cart_outlined, color: primaryColor),
                                    onPressed: () async {
                                      await cartManager.addToCart(data);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Added to Cart!')),
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        );
      },
    );
  }
}