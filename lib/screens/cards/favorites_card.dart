import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/services/cart_manager.dart';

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
                  // Removed .orderBy() to prevent composite index requirement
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

                    // Sort the items in-memory by 'createdAt' descending (newest first)
                    favorites.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;
                      final aTime = aData['createdAt'] as Timestamp?;
                      final bTime = bData['createdAt'] as Timestamp?;
                      if (aTime == null || bTime == null) return 0;
                      return bTime.compareTo(aTime);
                    });

                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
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

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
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
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Row(
                              children: [
                                // Product Image Box
                                Container(
                                  width: 75,
                                  constraints: const BoxConstraints(maxHeight: 85),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    color: isDarkMode ? AppColors.darkCard : Colors.white,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: imagePath.isNotEmpty
                                        ? (imagePath.startsWith('http')
                                            ? Image.network(imagePath, fit: BoxFit.contain)
                                            : Image.asset(imagePath, fit: BoxFit.contain, 
                                                errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported)))
                                        : const Icon(Icons.image_not_supported),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Details
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: textColor,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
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
                                // Add to Cart Button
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
                                // Remove Favorite Button
                                IconButton(
                                  icon: Icon(
                                    Icons.favorite,
                                    color: isDarkMode ? Colors.redAccent : Colors.red,
                                  ),
                                  onPressed: () => _removeFavorite(context, productId),
                                ),
                              ],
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