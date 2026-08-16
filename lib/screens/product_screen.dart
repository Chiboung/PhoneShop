import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:project_t1/config/app_colors.dart';
// If your product detail screen is located elsewhere, update this import accordingly:
// import '../screens/product_detail_screen.dart';
import '../models/product_model.dart';

class CategoryProductScreen extends StatefulWidget {
  const CategoryProductScreen({super.key});

  @override
  State<CategoryProductScreen> createState() => _CategoryProductScreenState();
}

class _CategoryProductScreenState extends State<CategoryProductScreen> {
  // 1. Available Categories
  final List<String> categories = [
    'All',
    'Phone',
    'Fashion',
    'Home',
    'Electronics',
  ];

  String selectedCategory = 'All';

  // 2. Build Dynamic Firestore Query based on selected category
  Query get _productsQuery {
    CollectionReference productsRef =
        FirebaseFirestore.instance.collection('products');

    if (selectedCategory == 'All') {
      return productsRef;
    } else {
      return productsRef.where('category', isEqualTo: selectedCategory);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : const Color(0xFFF5F5F5);
        final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final barColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final unselectedChipColor = isDarkMode ? Colors.grey[800] : Colors.grey[200];
        final unselectedTextColor = isDarkMode ? Colors.white70 : Colors.black87;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: const Color(0xFFFF4D6D),
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            title: const Text(
              'Products by Category',
              style: TextStyle(color: Colors.white),
            ),
          ),
          body: Column(
            children: [
              // 3. Horizontal Category Selector Bar
              Container(
                height: 50,
                color: barColor,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final isSelected = selectedCategory == category;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedCategory = category;
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFFF5000)
                              : unselectedChipColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          category,
                          style: TextStyle(
                            color: isSelected ? Colors.white : unselectedTextColor,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // 4. Products Masonry Grid (Refreshes automatically when query changes)
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _productsQuery.snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: AppColors.bgColor));
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Text(
                          'No products found in "$selectedCategory"',
                          style: TextStyle(color: textColor),
                        ),
                      );
                    }

                    final products = snapshot.data!.docs
                        .map((doc) => ProductModel.fromMap(
                              doc.data() as Map<String, dynamic>,
                              doc.id,
                            ))
                        .toList();

                    return MasonryGridView.count(
                      padding: const EdgeInsets.all(8),
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      itemCount: products.length,
                      itemBuilder: (context, index) {
                        return _buildProductCard(products[index], cardColor, textColor);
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

  Widget _buildProductCard(ProductModel item, Color cardColor, Color textColor) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          // Uncomment and update the route below to open your Product Detail Screen:
          /*
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProductDetailScreen(product: item),
            ),
          );
          */
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: item.imageUrl.isNotEmpty
                  ? Image.network(
                      item.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.broken_image, size: 40, color: Colors.grey),
                      ),
                    )
                  : Container(
                      color: Colors.grey[200],
                      child: const Icon(Icons.image, size: 40, color: Colors.grey),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.2,
                      color: textColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '\$${item.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Color(0xFFFF5000),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}