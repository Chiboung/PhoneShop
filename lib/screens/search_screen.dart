import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/Item_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {}); 
    });
  }

  @override
  void dispose() {
    if (_searchQuery.trim().isNotEmpty) {
      _saveSearchQueryStatic(_searchQuery);
    }
    _searchController.dispose();
    super.dispose();
  }

  void _saveSearchQueryStatic(String query) {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) return;

    final user = _auth.currentUser;
    final userId = user?.uid ?? 'anonymous_user';

    try {
      final historyRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('search_history');

      historyRef.where('query', isEqualTo: trimmedQuery).get().then((existingQuery) {
        if (existingQuery.docs.isNotEmpty) {
          historyRef.doc(existingQuery.docs.first.id).update({
            'timestamp': FieldValue.serverTimestamp(),
          });
        } else {
          historyRef.add({
            'query': trimmedQuery,
            'timestamp': FieldValue.serverTimestamp(),
          });
        }
      });
    } catch (e) {
      debugPrint('Error saving search history on exit: $e');
    }
  }

  Future<void> _saveSearchQuery(String query) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) return;

    final user = _auth.currentUser;
    final userId = user?.uid ?? 'anonymous_user';

    try {
      final historyRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('search_history');

      final existingQuery = await historyRef
          .where('query', isEqualTo: trimmedQuery)
          .get();

      if (existingQuery.docs.isNotEmpty) {
        await historyRef.doc(existingQuery.docs.first.id).update({
          'timestamp': FieldValue.serverTimestamp(),
        });
      } else {
        await historyRef.add({
          'query': trimmedQuery,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Error saving search history: $e');
    }
  }

  Future<void> _deleteHistoryItem(String docId) async {
    final user = _auth.currentUser;
    final userId = user?.uid ?? 'anonymous_user';

    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('search_history')
          .doc(docId)
          .delete();
    } catch (e) {
      debugPrint('Error deleting history item: $e');
    }
  }

  Future<void> _clearAllHistory() async {
    final user = _auth.currentUser;
    final userId = user?.uid ?? 'anonymous_user';

    try {
      final historyRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('search_history');
      
      final snapshots = await historyRef.get();
      for (var doc in snapshots.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      debugPrint('Error clearing history: $e');
    }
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
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Container(
          color: Colors.grey.withOpacity(0.1),
          child: const Icon(Icons.image_not_supported, color: Colors.grey),
        ),
      );
    }

    return Image.asset(
      imagePath,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Container(
        color: Colors.grey.withOpacity(0.1),
        child: const Icon(Icons.image_not_supported, color: Colors.grey),
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> data, bool isDarkMode) {
    final String title = data['name'] ?? 'No Title';
    final double price = (data['price'] ?? 0).toDouble();
    final String imagePath =
        data['image'] ?? data['imageUrl'] ?? 'assets/images/default.png';
    final double discount = (data['discount'] ?? 0).toDouble();
    final bool freeShipping = data['freeShipping'] ?? false;

    final double finalPrice =
        discount > 0 ? price - (price * (discount / 100)) : price;

    final cardBg = isDarkMode ? AppColors.darkCard : Colors.white;
    final cardBorder = isDarkMode ? Colors.grey[800]! : Colors.white;
    final textColor = isDarkMode ? Colors.white : Colors.black;

    return GestureDetector(
      onTap: () {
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
                      if (freeShipping)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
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
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '\$${finalPrice.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: AppColors.bgColor,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (discount > 0) ...[
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 3, vertical: 1),
                              decoration: BoxDecoration(
                                color: isDarkMode
                                    ? const Color(0xFF3A2E2B)
                                    : const Color(0xFFFFECE8),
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

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final userId = user?.uid ?? 'anonymous_user';

    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];

        return Scaffold(
          backgroundColor: backgroundColor,
          body: Column(
            children: [
              Container(
                color: isDarkMode ? AppColors.darkBg : AppColors.bgmain,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            height: 48,
                            width: 48,
                            margin: const EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(
                              color: isDarkMode
                                  ? Colors.white.withOpacity(0.08)
                                  : Colors.black.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: isDarkMode
                                    ? Colors.white.withOpacity(0.15)
                                    : Colors.black.withOpacity(0.08),
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              Icons.arrow_back,
                              color: isDarkMode ? Colors.white70 : Colors.black54,
                              size: 20,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: isDarkMode
                                  ? Colors.white.withOpacity(0.08)
                                  : Colors.black.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: isDarkMode
                                    ? Colors.white.withOpacity(0.15)
                                    : Colors.black.withOpacity(0.08),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    final val = _searchController.text.trim();
                                    if (val.isNotEmpty) {
                                      _saveSearchQuery(val);
                                      setState(() {
                                        _searchQuery = val.toLowerCase();
                                      });
                                    }
                                  },
                                  child: Icon(
                                    Icons.search,
                                    color: isDarkMode ? Colors.white70 : Colors.black54,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    autofocus: true,
                                    style: TextStyle(
                                      color: textColor,
                                      fontSize: 14,
                                    ),
                                    textInputAction: TextInputAction.search,
                                    onChanged: (value) {
                                      setState(() {
                                        _searchQuery = value.trim().toLowerCase();
                                      });
                                    },
                                    onSubmitted: (value) {
                                      if (value.trim().isNotEmpty) {
                                        _saveSearchQuery(value);
                                        setState(() {
                                          _searchQuery = value.trim().toLowerCase();
                                        });
                                      }
                                    },
                                    decoration: InputDecoration(
                                      hintText: 'Search items...',
                                      hintStyle: TextStyle(
                                        color: isDarkMode ? Colors.white60 : Colors.black54,
                                        fontSize: 14,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                                if (_searchController.text.isNotEmpty)
                                  GestureDetector(
                                    onTap: () {
                                      _searchController.clear();
                                      setState(() {
                                        _searchQuery = '';
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.clear,
                                        color: isDarkMode ? Colors.white70 : Colors.black54,
                                        size: 18,
                                      ),
                                    ),
                                  )
                                else
                                  Icon(
                                    Icons.camera_alt_outlined,
                                    color: isDarkMode ? Colors.white70 : Colors.black54,
                                    size: 20,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _searchQuery.isEmpty
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Recent Searches',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: subtitleColor,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _clearAllHistory,
                                  child: const Text(
                                    'Clear All',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: StreamBuilder<QuerySnapshot>(
                              stream: _firestore
                                  .collection('users')
                                  .doc(userId)
                                  .collection('search_history')
                                  .orderBy('timestamp', descending: true)
                                  .snapshots(),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Center(
                                    child: CircularProgressIndicator(
                                        color: AppColors.bgColor),
                                  );
                                }
                                if (!snapshot.hasData ||
                                    snapshot.data!.docs.isEmpty) {
                                  return Center(
                                    child: Text(
                                      'Type something to search items',
                                      style: TextStyle(color: subtitleColor),
                                    ),
                                  );
                                }

                                final docs = snapshot.data!.docs;

                                return ListView.builder(
                                  itemCount: docs.length,
                                  itemBuilder: (context, index) {
                                    final doc = docs[index];
                                    final data =
                                        doc.data() as Map<String, dynamic>;
                                    final queryText = data['query'] ?? '';

                                    return ListTile(
                                      leading: Icon(Icons.history,
                                          color: subtitleColor, size: 20),
                                      title: Text(
                                        queryText,
                                        style: TextStyle(color: textColor),
                                      ),
                                      trailing: IconButton(
                                        icon: Icon(Icons.close,
                                            size: 18, color: subtitleColor),
                                        onPressed: () =>
                                            _deleteHistoryItem(doc.id),
                                      ),
                                      onTap: () {
                                        _searchController.text = queryText;
                                        _saveSearchQuery(queryText);
                                        setState(() {
                                          _searchQuery = queryText.toLowerCase();
                                        });
                                      },
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      )
                    : StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('products')
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(
                                  color: AppColors.bgColor),
                            );
                          }

                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return Center(
                              child: Text(
                                'No items found',
                                style: TextStyle(color: textColor),
                              ),
                            );
                          }
                          final docs = snapshot.data!.docs.where((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final name = (data['name'] ?? '').toString().toLowerCase();
                            return name.contains(_searchQuery);
                          }).toList();

                          if (docs.isEmpty) {
                            return Center(
                              child: Text(
                                'No items found',
                                style: TextStyle(color: textColor),
                              ),
                            );
                          }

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
          ),
        );
      },
    );
  }
}