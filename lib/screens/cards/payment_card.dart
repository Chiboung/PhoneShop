import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';

class PaymentCard extends StatefulWidget {
  const PaymentCard({super.key});

  @override
  State<PaymentCard> createState() => _PaymentCardState();
}

class _PaymentCardState extends State<PaymentCard> {
  final ScrollController _scrollController = ScrollController();
  bool _isEditingEnabled = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showCardDialog(BuildContext context, {String? docId, Map<String, dynamic>? initialData}) {
    final bool isEditing = docId != null;
    final cardNumberController = TextEditingController(text: initialData?['cardNumber'] ?? '');
    final cardHolderController = TextEditingController(text: initialData?['cardHolder'] ?? '');
    final expiryController = TextEditingController(text: initialData?['expiry'] ?? '');
    final cvvController = TextEditingController(text: initialData?['cvv'] ?? '');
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
                    isEditing ? 'Edit MasterCard / Visa' : 'Add MasterCard / Visa',
                    style: TextStyle(color: dialogTextColor, fontWeight: FontWeight.bold),
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: cardHolderController,
                          style: TextStyle(color: dialogTextColor),
                          decoration: InputDecoration(
                            labelText: 'Cardholder Name',
                            labelStyle: TextStyle(color: subtitleColor),
                            border: const OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: cardNumberController,
                          style: TextStyle(color: dialogTextColor),
                          decoration: InputDecoration(
                            labelText: 'Card Number (e.g. 5412...)',
                            labelStyle: TextStyle(color: subtitleColor),
                            border: const OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                            ),
                          ),
                          keyboardType: TextInputType.number,
                          maxLength: 19,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: expiryController,
                                style: TextStyle(color: dialogTextColor),
                                decoration: InputDecoration(
                                  labelText: 'MM/YY',
                                  labelStyle: TextStyle(color: subtitleColor),
                                  border: const OutlineInputBorder(),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                                  ),
                                ),
                                keyboardType: TextInputType.datetime,
                                maxLength: 5,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: cvvController,
                                style: TextStyle(color: dialogTextColor),
                                decoration: InputDecoration(
                                  labelText: 'CVV',
                                  labelStyle: TextStyle(color: subtitleColor),
                                  border: const OutlineInputBorder(),
                                  enabledBorder: OutlineInputBorder(
                                    borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                                  ),
                                ),
                                keyboardType: TextInputType.number,
                                obscureText: true,
                                maxLength: 4,
                              ),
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
                        final holder = cardHolderController.text.trim();
                        final number = cardNumberController.text.trim();
                        final expiry = expiryController.text.trim();

                        if (holder.isEmpty || number.length < 15 || expiry.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter valid card details')),
                          );
                          return;
                        }

                        final user = FirebaseAuth.instance.currentUser;
                        if (user == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Error: No logged-in user found')),
                          );
                          return;
                        }

                        // Mask card number to keep last 4 digits (if full number is provided)
                        final maskedNumber = number.contains('*') 
                            ? number 
                            : '**** **** **** ${number.substring(number.length - 4)}';

                        setDialogState(() => isSaving = true);

                        try {
                          final Map<String, dynamic> cardData = {
                            'userId': user.uid,
                            'type': 'MasterCard / Visa',
                            'cardHolder': holder,
                            'cardNumber': maskedNumber,
                            'expiry': expiry,
                          };

                          if (isEditing) {
                            await FirebaseFirestore.instance
                                .collection('payment_methods')
                                .doc(docId)
                                .update(cardData);
                          } else {
                            cardData['createdAt'] = FieldValue.serverTimestamp();
                            await FirebaseFirestore.instance
                                .collection('payment_methods')
                                .add(cardData);
                          }

                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Card ${isEditing ? 'updated' : 'added'} successfully!')),
                            );
                          }
                        } catch (e) {
                          if (dialogContext.mounted) {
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
                          : Text(isEditing ? 'Update' : 'Save Card', style: const TextStyle(color: Colors.white)),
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

  Future<void> _deletePaymentCard(BuildContext context, String docId) async {
    await FirebaseFirestore.instance.collection('payment_methods').doc(docId).delete();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment card removed')),
      );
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
              'Payment Methods',
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            backgroundColor: backgroundColor,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                tooltip: 'Add Payment Method',
                onPressed: () => _showCardDialog(context),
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
          body: currentUser == null
              ? Center(
                  child: Text(
                    'Please log in to view payment methods',
                    style: TextStyle(color: subtitleColor, fontSize: 16),
                  ),
                )
              : StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('payment_methods')
                      .where('userId', isEqualTo: currentUser.uid)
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
                            'No credit/debit cards saved yet. Tap "+" on the top right to add one.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: subtitleColor, fontSize: 16),
                          ),
                        ),
                      );
                    }

                    final cards = snapshot.data!.docs.toList();

                    // Sort locally by 'createdAt' to show the newest cards first
                    cards.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;
                      final aTime = aData['createdAt'] as Timestamp?;
                      final bTime = bData['createdAt'] as Timestamp?;
                      if (aTime == null || bTime == null) return 0;
                      return bTime.compareTo(aTime);
                    });

                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(12),
                      itemCount: cards.length,
                      itemBuilder: (context, index) {
                        final doc = cards[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final docId = doc.id;

                        final cardNumber = data['cardNumber'] ?? '**** **** **** ****';
                        final cardHolder = data['cardHolder'] ?? 'Cardholder';
                        final expiry = data['expiry'] ?? '';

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
                                color: Colors.blueAccent.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.credit_card, color: Colors.blueAccent),
                            ),
                            title: Text(
                              cardNumber,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: textColor,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(
                                expiry.isNotEmpty 
                                    ? 'Holder: $cardHolder • Expires: $expiry' 
                                    : 'Holder: $cardHolder',
                                style: TextStyle(color: subtitleColor, fontSize: 13),
                              ),
                            ),
                            trailing: _isEditingEnabled
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 20,
                                          color: Colors.orangeAccent,
                                        ),
                                        tooltip: 'Edit Card',
                                        onPressed: () => _showCardDialog(context, docId: docId, initialData: data),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 20,
                                          color: Colors.redAccent,
                                        ),
                                        tooltip: 'Delete Card',
                                        onPressed: () => _deletePaymentCard(context, docId),
                                      ),
                                    ],
                                  )
                                : null,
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