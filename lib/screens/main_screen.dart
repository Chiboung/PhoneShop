import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/Item_detail_screen.dart';

import 'cart_screen.dart';
import 'category_screen.dart';
import 'search_screen.dart';
import 'user_profile_screen.dart';
//import 'item_detail_screen.dart'; // Make sure to import your ItemDetailScreen

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  final List<String> _categories = [
    'All',
    'iPhone',
    'Oppo',
    'Vivo',
    'Huawei',
    'Xiaomi',
  ];

  String _selectedCategory = 'All';

  Query get _productsQuery {
    final CollectionReference productsRef =
        FirebaseFirestore.instance.collection('products');

    if (_selectedCategory == 'All') {
      return productsRef;
    } else {
      return productsRef.where('model', isEqualTo: _selectedCategory);
    }
  }

  List<Widget> get _pages => [
        _buildHomeScreen(),
        const CategoryScreen(),
        const CartScreen(),
        const UserProfileScreen(),
      ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        //final scaffoldBg = isDarkMode ? AppColors.darkBg : AppColors.white;
        final navBarBg = isDarkMode ? const Color(0xFF1E1E1E) : AppColors.cobgColor;
        final unselectedItemColor = isDarkMode ? Colors.grey[400] : Colors.black;
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        //final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;
        //final textColor = isDarkMode ? Colors.white : Colors.black87;
        //final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];

        return Scaffold(
          backgroundColor: backgroundColor,
          body: IndexedStack(
            index: _selectedIndex,
            children: _pages,
          ),
          bottomNavigationBar: Container(
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 1, sigmaY: 1),
                child: Container(
                  decoration: BoxDecoration(
                    color: (isDarkMode ? Colors.black : Colors.white).withOpacity(0.15),
                    border: Border(
                      top: BorderSide(
                        color: (isDarkMode ? Colors.white : Colors.black).withOpacity(0.1),
                        width: 1.5,
                      ),
                    ),
                  ),
                  child: BottomNavigationBar(
                    currentIndex: _selectedIndex,
                    onTap: (index) => setState(() => _selectedIndex = index),
                    type: BottomNavigationBarType.fixed,
                    backgroundColor: navBarBg,
                    elevation: 0,
                    selectedItemColor: AppColors.bgColor,
                    unselectedItemColor: unselectedItemColor,
                    selectedFontSize: 11,
                    unselectedFontSize: 11,
                    items: const [
                      BottomNavigationBarItem(
                        icon: Icon(Icons.home_outlined),
                        activeIcon: Icon(Icons.home),
                        label: 'Home',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.grid_view_outlined),
                        activeIcon: Icon(Icons.grid_view),
                        label: 'Category',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.shopping_cart_outlined),
                        activeIcon: Icon(Icons.shopping_cart),
                        label: 'Cart',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.person_outline),
                        activeIcon: Icon(Icons.person),
                        label: 'Account',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHomeScreen() {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        return Column(
          children: [
            Container(
              color: isDarkMode ? AppColors.darkBg : AppColors.bgmain,
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SearchScreen(),
                            ),
                          );
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(21),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              height: 42,
                              decoration: BoxDecoration(
                                color: isDarkMode ? Colors.white.withOpacity(0.15) : Colors.black87.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(21),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.3),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Text(
                                      'Search products, models...',
                                      style: TextStyle(
                                        color: isDarkMode ? Colors.white70 : Colors.black87,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.camera_alt_outlined,
                                    color: isDarkMode ? Colors.white70 : Colors.black87,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    margin: const EdgeInsets.only(right: 4),
                                    height: 34,
                                    width: 48,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.25),
                                      borderRadius: BorderRadius.circular(17),
                                    ),
                                    child:Icon(
                                      Icons.search,
                                      color: isDarkMode ? Colors.white70 : Colors.black87,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: _categories.map((category) {
                            final isSelected = _selectedCategory == category;
                            return _buildTabItem(category, isSelected, isDarkMode);
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _productsQuery.snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.bgColor),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}', style: TextStyle(color: isDarkMode ? Colors.white : Colors.black)));
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.shopping_bag_outlined,
                            size: 64,
                            color: isDarkMode ? Colors.white54 : Colors.grey,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No products found in "$_selectedCategory"',
                            style: TextStyle(color: isDarkMode ? Colors.white70 : Colors.grey[700]),
                          ),
                        ],
                      ),
                    );
                  }

                  final docs = snapshot.data!.docs;

                  return MasonryGridView.count(
                    padding: const EdgeInsets.all(10),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final data = docs[index].data() as Map<String, dynamic>;
                      return _buildProductCard(data, isDarkMode);
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTabItem(String title, bool isSelected, bool isDarkMode) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategory = title;
        });
      },
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                color: isDarkMode ? Colors.white : Colors.black,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: isSelected ? 15 : 14,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 3,
              width: isSelected ? 18 : 0,
              decoration: BoxDecoration(
                color: isDarkMode ? Colors.white : Colors.black,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage(String imagePath) {
    if (imagePath.isEmpty) {
      return Container(
        color: Colors.grey.withOpacity(0.1),
        child: const Icon(Icons.image, size: 40, color: Colors.grey),
      );
    }

    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return Image.network(
        imagePath,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (_, __, ___) => Container(
          color: Colors.grey.withOpacity(0.1),
          child: const Icon(Icons.image_not_supported, color: Colors.grey),
        ),
      );
    }

    return Image.asset(
      imagePath,
      fit: BoxFit.cover,
      width: double.infinity,
      errorBuilder: (_, __, ___) => Container(
        color: Colors.grey.withOpacity(0.1),
        child: const Icon(Icons.image_not_supported, color: Colors.grey),
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> data, bool isDarkMode) {
    final String title = data['name'] ?? 'No Title';
    final double price = (data['price'] ?? 0).toDouble();
    final String imagePath = data['image'] ?? data['imageUrl'] ?? 'assets/images/default.png';
    final double discount = (data['discount'] ?? 0).toDouble();
    final bool freeShipping = data['freeShipping'] ?? false;

    final double finalPrice =
        discount > 0 ? price - (price * (discount / 100)) : price;

    final cardBg = isDarkMode ? AppColors.darkCard : Colors.white;
    final cardBorder = isDarkMode ? Colors.grey[800]! : Colors.white;
    final textColor = isDarkMode ? Colors.white : Colors.black;

    return GestureDetector(
      onTap: () {
        // Navigate to ItemDetailScreen and pass the product data map
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ItemDetailScreen(itemData: data),
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 1, sigmaY: 1),
          child: Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: cardBorder,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 120,
                    maxHeight: 330,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: _buildProductImage(imagePath),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (freeShipping)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          margin: const EdgeInsets.only(bottom: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00B578),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: const Text(
                            'Free Shipping',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.3,
                          color: textColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          const Text(
                            '\$',
                            style: TextStyle(
                              color: AppColors.bgColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            finalPrice.toStringAsFixed(2),
                            style: const TextStyle(
                              color: AppColors.bgColor,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (discount > 0) ...[
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                              decoration: BoxDecoration(
                                color: isDarkMode ? const Color(0xFF3A2E2B) : const Color(0xFFFFECE8),
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: Text(
                                '-${discount.toStringAsFixed(0)}%',
                                style: const TextStyle(
                                  color: AppColors.bgColor,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}