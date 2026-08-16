import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:project_t1/config/app_colors.dart';

class PromoCodeScreen extends StatefulWidget {
  const PromoCodeScreen({super.key});

  @override
  State<PromoCodeScreen> createState() => _PromoCodeScreenState();
}

class _PromoCodeScreenState extends State<PromoCodeScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isEditingEnabled = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showPromoDialog(BuildContext context, {DocumentSnapshot? existingDoc}) {
    final bool isEditing = existingDoc != null;
    final data = isEditing ? existingDoc.data() as Map<String, dynamic> : null;

    final codeController = TextEditingController(text: data?['code'] ?? '');
    final discountController = TextEditingController(
      text: data != null ? (data['discountValue'] ?? data['discountPercentage'] ?? '').toString() : '',
    );
    final maxUsesController = TextEditingController(
      text: data?['maxUses']?.toString() ?? '',
    );
    
    String selectedDiscountType = data?['discountType'] ?? 'percentage';
    Timestamp? existingExpiry = data?['expiresAt'];
    DateTime? selectedExpiryDate = existingExpiry?.toDate();
    int maxUsesPerUser = data?['maxUsesPerUser'] ?? 1;
    
    bool sendToAllUsers = false;
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return ValueListenableBuilder<bool>(
          valueListenable: appDarkModeNotifier,
          builder: (context, isDarkMode, child) {
            final dialogBgColor = isDarkMode ? AppColors.darkCard : Colors.white;
            final dialogTextColor = isDarkMode ? Colors.white : Colors.black87;
            final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];
            const primaryColor = AppColors.bgColor;

            return StatefulBuilder(
              builder: (context, setDialogState) {
                return AlertDialog(
                  backgroundColor: dialogBgColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  title: Text(
                    isEditing ? 'Edit Promo Code' : 'Add Promo Code',
                    style: TextStyle(color: dialogTextColor, fontWeight: FontWeight.bold),
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: codeController,
                          style: TextStyle(color: dialogTextColor),
                          decoration: InputDecoration(
                            labelText: 'Promo Code (e.g. SAVE20)',
                            labelStyle: TextStyle(color: subtitleColor),
                            border: const OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                            ),
                          ),
                          textCapitalization: TextCapitalization.characters,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Discount Type',
                          style: TextStyle(color: subtitleColor, fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: CheckboxListTile(
                                title: Text('Percentage (%)', style: TextStyle(color: dialogTextColor, fontSize: 13)),
                                value: selectedDiscountType == 'percentage',
                                activeColor: primaryColor,
                                contentPadding: EdgeInsets.zero,
                                controlAffinity: ListTileControlAffinity.leading,
                                onChanged: (val) {
                                  if (val == true) {
                                    setDialogState(() {
                                      selectedDiscountType = 'percentage';
                                      discountController.clear();
                                    });
                                  }
                                },
                              ),
                            ),
                            Expanded(
                              child: CheckboxListTile(
                                title: Text('Fixed (\$)', style: TextStyle(color: dialogTextColor, fontSize: 13)),
                                value: selectedDiscountType == 'fixed',
                                activeColor: primaryColor,
                                contentPadding: EdgeInsets.zero,
                                controlAffinity: ListTileControlAffinity.leading,
                                onChanged: (val) {
                                  if (val == true) {
                                    setDialogState(() {
                                      selectedDiscountType = 'fixed';
                                      discountController.clear();
                                    });
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: discountController,
                          style: TextStyle(color: dialogTextColor),
                          decoration: InputDecoration(
                            labelText: selectedDiscountType == 'percentage'
                                ? 'Discount Percentage (e.g. 15)'
                                : 'Discount Amount (e.g. 10.0)',
                            labelStyle: TextStyle(color: subtitleColor),
                            prefixText: selectedDiscountType == 'fixed' ? '\$ ' : null,
                            border: const OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                            ),
                          ),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            border: Border.all(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Uses Per User',
                                      style: TextStyle(color: dialogTextColor, fontWeight: FontWeight.w500),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'How many times a single user can use this',
                                      style: TextStyle(color: subtitleColor, fontSize: 11),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    color: maxUsesPerUser > 1 ? primaryColor : subtitleColor,
                                    onPressed: maxUsesPerUser > 1
                                        ? () => setDialogState(() => maxUsesPerUser--)
                                        : null,
                                  ),
                                  Text(
                                    '$maxUsesPerUser',
                                    style: TextStyle(
                                      color: dialogTextColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    color: primaryColor,
                                    onPressed: () => setDialogState(() => maxUsesPerUser++),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        CheckboxListTile(
                          title: Text('Send to all users instantly', style: TextStyle(color: dialogTextColor, fontSize: 13)),
                          subtitle: Text('Adds code to all user accounts (No total limit)', style: TextStyle(color: subtitleColor, fontSize: 11)),
                          value: sendToAllUsers,
                          activeColor: primaryColor,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          onChanged: (val) {
                            setDialogState(() {
                              sendToAllUsers = val ?? false;
                            });
                          },
                        ),
                        const SizedBox(height: 10),
                        if (!sendToAllUsers) ...[
                          TextField(
                            controller: maxUsesController,
                            style: TextStyle(color: dialogTextColor),
                            decoration: InputDecoration(
                              labelText: 'Total Uses Limit (e.g. 50)',
                              labelStyle: TextStyle(color: subtitleColor),
                              helperText: 'Leave empty for unlimited total uses',
                              helperStyle: TextStyle(color: isDarkMode ? Colors.grey[500] : Colors.grey[600]),
                              border: const OutlineInputBorder(),
                              enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                              ),
                            ),
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 16),
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              selectedExpiryDate == null
                                  ? 'No Expiry Date'
                                  : 'Expires: ${selectedExpiryDate!.year}-${selectedExpiryDate!.month.toString().padLeft(2, '0')}-${selectedExpiryDate!.day.toString().padLeft(2, '0')}',
                              style: TextStyle(fontSize: 13, color: dialogTextColor),
                            ),
                            TextButton(
                              onPressed: () async {
                                final DateTime? pickedDate = await showDatePicker(
                                  context: context,
                                  initialDate: selectedExpiryDate ?? DateTime.now().add(const Duration(days: 7)),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                                );
                                if (pickedDate != null) {
                                  setDialogState(() {
                                    selectedExpiryDate = DateTime(
                                      pickedDate.year,
                                      pickedDate.month,
                                      pickedDate.day,
                                      23,
                                      59,
                                      59,
                                    );
                                  });
                                }
                              },
                              child: const Text('Select Date'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
                      child: Text('Cancel', style: TextStyle(color: subtitleColor)),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                      onPressed: isSaving ? null : () async {
                        final code = codeController.text.trim().toUpperCase();
                        final discountStr = discountController.text.trim();
                        final discountValue = double.tryParse(discountStr) ?? 0.0;
                        
                        final int? maxUses = sendToAllUsers 
                            ? null 
                            : (maxUsesController.text.trim().isNotEmpty ? int.tryParse(maxUsesController.text.trim()) : null);

                        if (code.isEmpty || discountValue <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter a valid code and discount value')),
                          );
                          return;
                        }

                        if (selectedDiscountType == 'percentage' && discountValue > 100) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Percentage discount cannot exceed 100%')),
                          );
                          return;
                        }

                        setDialogState(() => isSaving = true);

                        try {
                          final promoData = {
                            'code': code,
                            'discountType': selectedDiscountType,
                            'discountValue': discountValue,
                            'maxUses': maxUses,
                            'maxUsesPerUser': maxUsesPerUser,
                            'expiresAt': selectedExpiryDate != null
                                ? Timestamp.fromDate(selectedExpiryDate!)
                                : null,
                            'active': true,
                          };

                          String promoDocId;

                          if (isEditing) {
                            promoDocId = existingDoc.id;
                            await FirebaseFirestore.instance
                                .collection('promocodes')
                                .doc(promoDocId)
                                .update(promoData);
                          } else {
                            promoData['timesUsed'] = 0;
                            promoData['createdAt'] = FieldValue.serverTimestamp();
                            
                            final docRef = await FirebaseFirestore.instance.collection('promocodes').add(promoData);
                            promoDocId = docRef.id;
                          }

                          if (sendToAllUsers) {
                            final usersSnapshot = await FirebaseFirestore.instance.collection('users').get();
                            final batch = FirebaseFirestore.instance.batch();

                            for (var userDoc in usersSnapshot.docs) {
                              batch.update(userDoc.reference, {
                                'redeemedPromos': FieldValue.arrayUnion([promoDocId])
                              });
                            }
                            await batch.commit();
                          }

                          if (context.mounted) {
                            Navigator.pop(dialogContext);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Promo code "$code" ${isEditing ? 'updated' : 'added'} successfully!')),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: $e')),
                            );
                          }
                        } finally {
                          if (dialogContext.mounted) {
                            setDialogState(() => isSaving = false);
                          }
                        }
                      },
                      child: isSaving
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(isEditing ? 'Update' : 'Save', style: const TextStyle(color: Colors.white)),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _deletePromoCode(BuildContext context, String docId) async {
    await FirebaseFirestore.instance.collection('promocodes').doc(docId).delete();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Promo code deleted')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
              'Available Promo Codes',
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            backgroundColor: backgroundColor,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                tooltip: 'Add Promo Code',
                onPressed: () => _showPromoDialog(context),
              ),
              IconButton(
                icon: Icon(
                  _isEditingEnabled ? Icons.done : Icons.edit,
                  color: _isEditingEnabled ? Colors.green : textColor,
                ),
                tooltip: _isEditingEnabled ? 'Done Editing' : 'Enable Editing',
                onPressed: () {
                  setState(() {
                    _isEditingEnabled = !_isEditingEnabled;
                  });
                },
              ),
            ],
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('promocodes')
                .where('active', isEqualTo: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: primaryColor));
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                      'No active promo codes available right now. Tap "+" on the top right to add one.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: subtitleColor, fontSize: 16),
                    ),
                  ),
                );
              }

              final promoDocs = snapshot.data!.docs;

              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(12),
                itemCount: promoDocs.length,
                itemBuilder: (context, index) {
                  final doc = promoDocs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final docId = doc.id;

                  final String code = data['code'] ?? '';
                  final String discountType = data['discountType'] ?? 'percentage';
                  
                  final double discountValue = data['discountValue'] != null
                      ? (data['discountValue'] as num).toDouble()
                      : (data['discountPercentage'] ?? 0).toDouble();

                  final int timesUsed = data['timesUsed'] ?? 0;
                  final int? maxUses = data['maxUses'];
                  final int maxUsesPerUser = data['maxUsesPerUser'] ?? 1;
                  final Timestamp? expiresAt = data['expiresAt'];

                  bool isExpired = false;
                  String expiryText = 'No expiry date';
                  if (expiresAt != null) {
                    final expiryDate = expiresAt.toDate();
                    isExpired = DateTime.now().isAfter(expiryDate);
                    expiryText = 'Expires: ${expiryDate.year}-${expiryDate.month.toString().padLeft(2, '0')}-${expiryDate.day.toString().padLeft(2, '0')}';
                  }

                  String discountLabelText = discountType == 'fixed'
                      ? 'Get \$${discountValue.toStringAsFixed(2)} OFF on your order'
                      : 'Get ${discountValue.toStringAsFixed(0)}% OFF on your order';

                  String usageText = maxUses != null
                      ? 'Used: $timesUsed / $maxUses (Limit: $maxUsesPerUser/user)'
                      : 'Used: $timesUsed times (Limit: $maxUsesPerUser/user)';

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
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isExpired ? Colors.red.withOpacity(0.15) : primaryColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          isExpired ? Icons.event_busy : Icons.local_offer,
                          color: isExpired ? Colors.red : primaryColor,
                        ),
                      ),
                      title: Text(
                        code,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: textColor,
                          letterSpacing: 1.1,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              discountLabelText,
                              style: TextStyle(color: subtitleColor, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$usageText • $expiryText',
                              style: TextStyle(
                                color: isExpired ? Colors.red : subtitleColor,
                                fontSize: 11,
                                fontWeight: isExpired ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.copy,
                              size: 20,
                              color: isDarkMode ? Colors.blueAccent : Colors.blue,
                            ),
                            tooltip: 'Copy Code',
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: code));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Copied "$code" to clipboard!')),
                              );
                            },
                          ),
                          if (_isEditingEnabled) ...[
                            IconButton(
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 20,
                                color: Colors.orangeAccent,
                              ),
                              tooltip: 'Edit Code',
                              onPressed: () => _showPromoDialog(context, existingDoc: doc),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 20,
                                color: Colors.redAccent,
                              ),
                              tooltip: 'Delete Code',
                              onPressed: () => _deletePromoCode(context, docId),
                            ),
                          ],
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