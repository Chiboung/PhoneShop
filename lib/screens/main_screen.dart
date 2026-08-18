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

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  final List<String> _categories = [
    'All', 'iPhone', 'Oppo', 'Vivo', 'Huawei', 'Xiaomi',
  ];

  String _selectedCategory = 'All';

  Query get _productsQuery {
    final CollectionReference productsRef = FirebaseFirestore.instance.collection('products');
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
        final navBarBg = isDarkMode ? const Color(0xFF1E1E1E) : AppColors.cobgColor;
        final unselectedItemColor = isDarkMode ? Colors.grey[400] : Colors.black;
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;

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
                      top: BorderSide(color: (isDarkMode ? Colors.white : Colors.black).withOpacity(0.1), width: 1.5),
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
                      BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
                      BottomNavigationBarItem(icon: Icon(Icons.grid_view_outlined), activeIcon: Icon(Icons.grid_view), label: 'Category'),
                      BottomNavigationBarItem(icon: Icon(Icons.shopping_cart_outlined), activeIcon: Icon(Icons.shopping_cart), label: 'Cart'),
                      BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Account'),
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
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SearchScreen())),
                        child: Container(
                          height: 42,
                          decoration: BoxDecoration(
                            color: isDarkMode ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(21),
                          ),
                          child: const Row(
                            children: [
                              SizedBox(width: 14),
                              Expanded(child: Text('Search products...', style: TextStyle(fontSize: 14))),
                              Icon(Icons.search, size: 20),
                              SizedBox(width: 14),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: _categories.map((category) => _buildTabItem(category, _selectedCategory == category, isDarkMode)).toList(),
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
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: AppColors.bgColor));
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text('No products found'));
                  
                  final docs = snapshot.data!.docs;
                  return MasonryGridView.count(
                    padding: const EdgeInsets.all(10),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    itemCount: docs.length,
                    itemBuilder: (context, index) => _buildProductCard(docs[index].data() as Map<String, dynamic>, isDarkMode),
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
      onTap: () => setState(() => _selectedCategory = title),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(title, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      ),
    );
  }

  Widget _buildProductImage(String imagePath) {
    return (imagePath.startsWith('http')) 
        ? Image.network(imagePath, fit: BoxFit.contain) 
        : Image.asset(imagePath, fit: BoxFit.contain);
  }

  Widget _buildProductCard(Map<String, dynamic> data, bool isDarkMode) {
    final String title = data['name'] ?? 'No Title';
    final double price = (data['price'] ?? 0).toDouble();
    final String imagePath = data['image'] ?? data['imageUrl'] ?? 'assets/images/default.png';
    final double discount = (data['discount'] ?? 0).toDouble();
    final double finalPrice = discount > 0 ? price - (price * (discount / 100)) : price;

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ItemDetailScreen(itemData: data))),
      child: Container(
        decoration: BoxDecoration(
          color: isDarkMode ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 190, 
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: _buildProductImage(imagePath),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text('\$${finalPrice.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.bgColor, fontSize: 15, fontWeight: FontWeight.bold)),
                      if (discount > 0) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                          child: Text('-${discount.toStringAsFixed(0)}%', style: const TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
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
    );
  }
}