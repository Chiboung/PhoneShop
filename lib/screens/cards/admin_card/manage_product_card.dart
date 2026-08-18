import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/cards/admin_card/product_add_screen.dart';
import 'package:project_t1/screens/cards/admin_card/product_edit.dart';

class ManageProductsCard extends StatefulWidget {
  const ManageProductsCard({super.key});

  @override
  State<ManageProductsCard> createState() => _ManageProductsCardState();
}

class _ManageProductsCardState extends State<ManageProductsCard> {
  String _selectedModelFilter = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  bool _isEditingMode = false;

  void _confirmDelete(BuildContext context, String docId) {
    showDialog(
      context: context,
      builder: (context) => ValueListenableBuilder<bool>(
        valueListenable: appDarkModeNotifier,
        builder: (context, isDarkMode, child) {
          final dialogBg = isDarkMode ? AppColors.darkCard : Colors.white;
          final textColor = isDarkMode ? Colors.white : Colors.black87;
          final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];

          return AlertDialog(
            backgroundColor: dialogBg,
            title: Text('Delete Product', style: TextStyle(color: textColor)),
            content: Text('Are you sure you want to delete this product?', style: TextStyle(color: subtitleColor)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel', style: TextStyle(color: subtitleColor)),
              ),
              TextButton(
                onPressed: () async {
                  await FirebaseFirestore.instance.collection('products').doc(docId).delete();
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Delete', style: TextStyle(color: Colors.red)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildUnderlineTab(String label, int count, Color textColor, bool isDarkMode) {
    final bool isSelected = _selectedModelFilter.toLowerCase() == label.toLowerCase();
    const primaryColor = AppColors.bgColor;
    final subColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedModelFilter = label;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? textColor : subColor,
                    ),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 4),
                    Text(
                      '($count)',
                      style: TextStyle(
                        fontSize: 12,
                        color: isSelected ? primaryColor : subColor,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Container(
                height: 2.5,
                width: 24,
                decoration: BoxDecoration(
                  color: isSelected ? textColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color? subtitleColor(bool isDarkMode) => isDarkMode ? Colors.grey[400] : Colors.grey[600];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final subColor = subtitleColor(isDarkMode);
        const primaryColor = AppColors.bgColor;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            title: Text(
              _selectedModelFilter == 'All' ? 'Manage Products' : 'Manage $_selectedModelFilter',
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            backgroundColor: backgroundColor,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
            actions: [
              IconButton(
                icon: Icon(
                  _isEditingMode ? Icons.done : Icons.edit,
                  color: _isEditingMode ? Colors.green : textColor,
                ),
                tooltip: _isEditingMode ? 'Done' : 'Edit Mode',
                onPressed: () {
                  setState(() {
                    _isEditingMode = !_isEditingMode;
                  });
                },
              ),
              IconButton(
                icon: Icon(Icons.add, color: textColor),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddProductScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('products')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: primaryColor));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Text(
                    'No products found. Tap + to add one.',
                    style: TextStyle(color: subColor),
                  ),
                );
              }

              final allProducts = snapshot.data!.docs;

              int allCount = allProducts.length;
              int iphoneCount = 0;
              int oppoCount = 0;
              int vivoCount = 0;
              int huaweiCount = 0;
              int xiaomiCount = 0;

              for (var doc in allProducts) {
                final data = doc.data() as Map<String, dynamic>;
                final model = (data['model'] ?? '').toString().toLowerCase();
                if (model.contains('iphone')) {
                  iphoneCount++;
                } else if (model.contains('oppo')) {
                  oppoCount++;
                } else if (model.contains('vivo')) {
                  vivoCount++;
                } else if (model.contains('huawei')) {
                  huaweiCount++;
                } else if (model.contains('xiaomi')) {
                  xiaomiCount++;
                }
              }

              final products = allProducts.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final model = (data['model'] ?? '').toString().toLowerCase();
                final name = (data['name'] ?? '').toString().toLowerCase();

                bool matchesTab = true;
                if (_selectedModelFilter != 'All') {
                  matchesTab = model.contains(_selectedModelFilter.toLowerCase());
                }

                bool matchesSearch = true;
                if (_searchQuery.trim().isNotEmpty) {
                  final query = _searchQuery.trim().toLowerCase();
                  matchesSearch = name.contains(query) || model.contains(query);
                }

                return matchesTab && matchesSearch;
              }).toList();

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                    child: TextField(
                      controller: _searchController,
                      style: TextStyle(color: textColor, fontSize: 14),
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Search products by name or model...',
                        hintStyle: TextStyle(color: subColor, fontSize: 14),
                        prefixIcon: Icon(Icons.search, color: subColor),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: Icon(Icons.clear, color: subColor),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                  });
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: cardColor,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: isDarkMode ? Colors.grey[800]! : Colors.grey[200]!,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: primaryColor, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    color: cardColor,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildUnderlineTab('All', allCount, textColor, isDarkMode),
                          _buildUnderlineTab('iPhone', iphoneCount, textColor, isDarkMode),
                          _buildUnderlineTab('Oppo', oppoCount, textColor, isDarkMode),
                          _buildUnderlineTab('Vivo', vivoCount, textColor, isDarkMode),
                          _buildUnderlineTab('Huawei', huaweiCount, textColor, isDarkMode),
                          _buildUnderlineTab('Xiaomi', xiaomiCount, textColor, isDarkMode),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: products.isEmpty
                        ? Center(
                            child: Text(
                              'No products found matching your search.',
                              style: TextStyle(color: subColor),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: products.length,
                            itemBuilder: (context, index) {
                              final doc = products[index];
                              final data = doc.data() as Map<String, dynamic>;

                              final String name = data['name'] ?? 'No Name';
                              final String model = data['model'] ?? '';
                              final double price = (data['price'] ?? 0).toDouble();
                              final String imagePath = data['image'] ?? 'assets/images/default.png';
                              final String text = data['text'] ?? '';
                              final double discount = (data['discount'] ?? 0).toDouble();

                              final double finalPrice = discount > 0 ? price - (price * (discount / 100)) : price;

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
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      // ជំនួសផ្នែក Container នៃរូបភាពដែលមានស្រាប់ជាមួយកូដនេះ៖
                                      Container(
                                        width: 80, // កំណត់ទទឹងថេរ
                                        height: 80, // កំណត់កម្ពស់ថេរ
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(10),
                                          color: cardColor,
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(10),
                                          child: imagePath.startsWith('http')
                                              ? Image.network(
                                                  imagePath,
                                                  fit: BoxFit.contain,
                                                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.grey),
                                                )
                                              : Image.asset(
                                                  imagePath,
                                                  fit: BoxFit.contain,
                                                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.grey),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    name,
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 15,
                                                      color: textColor,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (discount > 0)
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: Colors.redAccent,
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: Text(
                                                      '-${discount.toStringAsFixed(0)}%',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            if (model.isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                'Model: $model',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: subColor,
                                                ),
                                              ),
                                            ],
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
                                                      color: subColor,
                                                      decoration: TextDecoration.lineThrough,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            if (text.isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                text,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: subColor,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      if (_isEditingMode) ...[
                                        IconButton(
                                          icon: Icon(
                                            Icons.edit_outlined,
                                            color: isDarkMode ? Colors.blueAccent : Colors.blue,
                                          ),
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => EditProductScreen(productDoc: doc),
                                              ),
                                            );
                                          },
                                        ),
                                        
                                        IconButton(
                                          icon: Icon(
                                            Icons.delete_outline,
                                            color: isDarkMode ? Colors.redAccent : Colors.red,
                                          ),
                                          onPressed: () => _confirmDelete(context, doc.id),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}