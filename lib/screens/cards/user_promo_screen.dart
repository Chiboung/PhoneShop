import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:project_t1/config/app_colors.dart';

class UserPromoScreen extends StatefulWidget {
  const UserPromoScreen({super.key});

  @override
  State<UserPromoScreen> createState() => _UserPromoScreenState();
}

class _UserPromoScreenState extends State<UserPromoScreen> {
  final TextEditingController _codeController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  // Function to redeem and add a promo code for the current user
  Future<void> _redeemPromoCode(BuildContext context) async {
    final String codeInput = _codeController.text.trim().toUpperCase();
    if (codeInput.isEmpty) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      // 1. Check if the promo code exists in Firestore
      final querySnapshot = await FirebaseFirestore.instance
          .collection('promocodes')
          .where('code', isEqualTo: codeInput)
          .where('active', isEqualTo: true)
          .get();

      if (querySnapshot.docs.isEmpty) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid or expired promo code.')),
        );
        setState(() => _isLoading = false);
        return;
      }

      final promoDoc = querySnapshot.docs.first;
      final promoData = promoDoc.data();
      final String promoId = promoDoc.id;

      // Check Expiry Date if any
      Timestamp? expiresAt = promoData['expiresAt'];
      if (expiresAt != null && DateTime.now().isAfter(expiresAt.toDate())) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This promo code has expired.')),
        );
        setState(() => _isLoading = false);
        return;
      }

      // 2. Check if user has already redeemed this code
      final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final userSnapshot = await userRef.get();
      List<dynamic> redeemedCodes = [];

      if (userSnapshot.exists && userSnapshot.data()!.containsKey('redeemedPromos')) {
        redeemedCodes = List.from(userSnapshot.data()!['redeemedPromos']);
      }

      if (redeemedCodes.contains(promoId)) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You have already redeemed this promo code!')),
        );
        setState(() => _isLoading = false);
        return;
      }

      // 3. Add to user's redeemed list
      redeemedCodes.add(promoId);
      await userRef.update({'redeemedPromos': redeemedCodes});

      // 4. Increment usage counts on the promo document
      int currentTimesUsed = promoData['timesUsed'] ?? 0;
      await FirebaseFirestore.instance
          .collection('promocodes')
          .doc(promoId)
          .update({'timesUsed': currentTimesUsed + 1});

      _codeController.clear();
      if (!context.mounted) return;
      Navigator.pop(context); // Close the dialog
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Promo code successfully redeemed!')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error redeeming code: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Show dialog to enter promo code
  void _showAddPromoDialog(BuildContext context, Color cardColor, Color textColor, Color subtitleColor) {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text(
                'Enter Promo Code',
                style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
              ),
              content: TextField(
                controller: _codeController,
                style: TextStyle(color: textColor),
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: 'e.g. SAVE20',
                  hintStyle: TextStyle(color: subtitleColor),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: subtitleColor),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: AppColors.bgColor),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    _codeController.clear();
                    Navigator.pop(context);
                  },
                  child: Text('Cancel', style: TextStyle(color: subtitleColor)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.bgColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _isLoading
                      ? null
                      : () async {
                          setStateDialog(() => _isLoading = true);
                          await _redeemPromoCode(context);
                          setStateDialog(() => _isLoading = false);
                        },
                  child: _isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Redeem', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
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
        final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final Color subtitleColor = isDarkMode ? (Colors.grey[400] ?? Colors.grey) : (Colors.grey[600] ?? Colors.grey);
        const primaryColor = AppColors.bgColor;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            title: Text(
              'My Promo Codes',
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            iconTheme: IconThemeData(color: textColor),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_circle_outline, size: 26),
                color: primaryColor,
                tooltip: 'Add Promo Code',
                onPressed: () => _showAddPromoDialog(context, cardColor, textColor, subtitleColor),
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Redeemed Promos',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                ),
                const SizedBox(height: 12),

                // Stream user data to find redeemed promo IDs
                Expanded(
                  child: user == null
                      ? Center(child: Text('Please log in to view your promo codes.', style: TextStyle(color: subtitleColor)))
                      : StreamBuilder<DocumentSnapshot>(
                          stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
                          builder: (context, userSnapshot) {
                            if (userSnapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator(color: primaryColor));
                            }

                            if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                              return Center(child: Text('No redeemed promos yet.', style: TextStyle(color: subtitleColor)));
                            }

                            final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                            final List<dynamic> redeemedPromos = userData['redeemedPromos'] ?? [];

                            if (redeemedPromos.isEmpty) {
                              return Center(
                                child: Text(
                                  'You haven\'t redeemed any promo codes yet.\nTap the "+" button above to add a code!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: subtitleColor, fontSize: 14),
                                ),
                              );
                            }

                            // Fetch promo code documents matching redeemed IDs
                            return StreamBuilder<QuerySnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('promocodes')
                                  .where(FieldPath.documentId, whereIn: redeemedPromos)
                                  .snapshots(),
                              builder: (context, promoSnapshot) {
                                if (promoSnapshot.connectionState == ConnectionState.waiting) {
                                  return const Center(child: CircularProgressIndicator(color: primaryColor));
                                }

                                if (!promoSnapshot.hasData || promoSnapshot.data!.docs.isEmpty) {
                                  return Center(child: Text('No active promo codes found.', style: TextStyle(color: subtitleColor)));
                                }

                                final promoDocs = promoSnapshot.data!.docs;

                                // Pre-calculate usage status for all fetched promo codes to sort them
                                return FutureBuilder<List<Map<String, dynamic>>>(
                                  future: Future.wait(promoDocs.map((promoDoc) async {
                                    final promoData = promoDoc.data() as Map<String, dynamic>;
                                    final String docId = promoDoc.id;

                                    bool isAlreadyUsed = false;
                                    final usageDoc = await FirebaseFirestore.instance
                                        .collection('promocodes')
                                        .doc(docId)
                                        .collection('usedBy')
                                        .doc(user.uid)
                                        .get();

                                    if (usageDoc.exists && usageDoc.data() != null) {
                                      final usageData = usageDoc.data() as Map<String, dynamic>;
                                      final int count = usageData['count'] ?? 0;
                                      final int maxUsesPerUser = promoData['maxUsesPerUser'] ?? 1;
                                      if (count >= maxUsesPerUser) {
                                        isAlreadyUsed = true;
                                      }
                                    }

                                    return {
                                      'doc': promoDoc,
                                      'isAlreadyUsed': isAlreadyUsed,
                                    };
                                  })),
                                  builder: (context, sortedSnapshot) {
                                    if (!sortedSnapshot.hasData) {
                                      return const Center(child: CircularProgressIndicator(color: primaryColor));
                                    }

                                    final sortedList = sortedSnapshot.data!;
                                    // Sort so that unused/active promos come first, and already-used promos go to the bottom
                                    sortedList.sort((a, b) => (a['isAlreadyUsed'] ? 1 : 0).compareTo(b['isAlreadyUsed'] ? 1 : 0));

                                    return ListView.builder(
                                      itemCount: sortedList.length,
                                      itemBuilder: (context, index) {
                                        final item = sortedList[index];
                                        final QueryDocumentSnapshot promoDoc = item['doc'];
                                        final bool isAlreadyUsed = item['isAlreadyUsed'];

                                        final promoData = promoDoc.data() as Map<String, dynamic>;
                                        final String code = promoData['code'] ?? '';
                                        final String discountType = promoData['discountType'] ?? 'percentage';
                                        final double discountValue = promoData['discountValue'] != null
                                            ? (promoData['discountValue'] as num).toDouble()
                                            : (promoData['discountPercentage'] ?? 0).toDouble();

                                        Timestamp? expiresAt = promoData['expiresAt'];
                                        String expiryText = 'No expiration date';
                                        if (expiresAt != null) {
                                          final dt = expiresAt.toDate();
                                          expiryText = 'Expires: ${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
                                        }

                                        String discountLabel = discountType == 'fixed'
                                            ? 'Total Discount: \$${discountValue.toStringAsFixed(2)} OFF'
                                            : 'Total Discount: ${discountValue.toStringAsFixed(0)}% OFF';

                                        final adjustedCardColor = isAlreadyUsed 
                                            ? (isDarkMode ? Colors.black54 : Colors.grey[350]!) 
                                            : cardColor;

                                        return Opacity(
                                          opacity: isAlreadyUsed ? 0.7 : 1.0,
                                          child: Container(
                                            margin: const EdgeInsets.only(bottom: 12),
                                            decoration: BoxDecoration(
                                              color: adjustedCardColor,
                                              borderRadius: BorderRadius.circular(10),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.03),
                                                  blurRadius: 6,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            child: ListTile(
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                              leading: Container(
                                                padding: const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: isAlreadyUsed ? Colors.grey.withOpacity(0.3) : primaryColor.withOpacity(0.15),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Icon(
                                                  isAlreadyUsed ? Icons.check_circle : Icons.local_offer,
                                                  color: isAlreadyUsed ? Colors.grey[600] : primaryColor,
                                                ),
                                              ),
                                              title: Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      code,
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 16,
                                                        color: isAlreadyUsed ? subtitleColor : textColor,
                                                        letterSpacing: 1.1,
                                                      ),
                                                    ),
                                                  ),
                                                  if (isAlreadyUsed)
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                      decoration: BoxDecoration(
                                                        color: Colors.grey.withOpacity(0.4),
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: Text(
                                                        'Already Used',
                                                        style: TextStyle(
                                                          color: isDarkMode ? Colors.grey[300] : Colors.grey[800],
                                                          fontSize: 10,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                      ),
                                                    )
                                                  else
                                                    IconButton(
                                                      icon: const Icon(Icons.copy, size: 20),
                                                      color: primaryColor,
                                                      tooltip: 'Copy Code',
                                                      onPressed: () {
                                                        Clipboard.setData(ClipboardData(text: code));
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          SnackBar(content: Text('Copied "$code" to clipboard!')),
                                                        );
                                                      },
                                                    ),
                                                ],
                                              ),
                                              subtitle: Padding(
                                                padding: const EdgeInsets.only(top: 4.0),
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      discountLabel,
                                                      style: TextStyle(
                                                        color: isAlreadyUsed ? subtitleColor : textColor,
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w500,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      expiryText,
                                                      style: TextStyle(color: subtitleColor, fontSize: 12),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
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
          ),
        );
      },
    );
  }
}