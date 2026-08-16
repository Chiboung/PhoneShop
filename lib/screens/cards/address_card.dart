import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';

class AddressCard extends StatefulWidget {
  const AddressCard({super.key});

  @override
  State<AddressCard> createState() => _AddressCardState();
}

class _AddressCardState extends State<AddressCard> {
  final ScrollController _scrollController = ScrollController();
  bool _isEditingEnabled = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showAddressDialog(BuildContext context, {String? docId, Map<String, dynamic>? initialData}) {
    final titleController = TextEditingController(text: initialData?['title'] ?? 'Home Address');
    final addressController = TextEditingController(text: initialData?['address'] ?? '');
    final phoneController = TextEditingController(text: initialData?['phone'] ?? '');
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
                    docId == null ? 'Add Address' : 'Edit Address',
                    style: TextStyle(color: dialogTextColor, fontWeight: FontWeight.bold),
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: titleController,
                          style: TextStyle(color: dialogTextColor),
                          decoration: InputDecoration(
                            labelText: 'Address Title (e.g. Home, Work)',
                            labelStyle: TextStyle(color: subtitleColor),
                            border: const OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: addressController,
                          style: TextStyle(color: dialogTextColor),
                          decoration: InputDecoration(
                            labelText: 'Street / City / Country',
                            labelStyle: TextStyle(color: subtitleColor),
                            border: const OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                            ),
                          ),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: phoneController,
                          style: TextStyle(color: dialogTextColor),
                          decoration: InputDecoration(
                            labelText: 'Phone Number',
                            labelStyle: TextStyle(color: subtitleColor),
                            border: const OutlineInputBorder(),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                            ),
                          ),
                          keyboardType: TextInputType.phone,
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
                        final title = titleController.text.trim();
                        final address = addressController.text.trim();
                        final phone = phoneController.text.trim();

                        if (title.isEmpty || address.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter a title and address')),
                          );
                          return;
                        }

                        final currentUser = FirebaseAuth.instance.currentUser;
                        if (currentUser == null) return;

                        setDialogState(() => isSaving = true);

                        try {
                          final Map<String, dynamic> data = {
                            'title': title,
                            'address': address,
                            'phone': phone,
                            'userId': currentUser.uid,
                          };

                          if (docId == null) {
                            data['createdAt'] = FieldValue.serverTimestamp();
                            await FirebaseFirestore.instance.collection('addresses').add(data);
                          } else {
                            await FirebaseFirestore.instance.collection('addresses').doc(docId).update(data);
                          }

                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Address ${docId == null ? 'added' : 'updated'} successfully!')),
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
                          : Text(docId == null ? 'Save' : 'Update', style: const TextStyle(color: Colors.white)),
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

  Future<void> _deleteAddress(BuildContext context, String docId) async {
    await FirebaseFirestore.instance.collection('addresses').doc(docId).delete();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Address deleted successfully')),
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
              'Shipping Address',
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            backgroundColor: backgroundColor,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                tooltip: 'Add Address',
                onPressed: () => _showAddressDialog(context),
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
                    'Please log in to view shipping addresses',
                    style: TextStyle(color: subtitleColor, fontSize: 16),
                  ),
                )
              : StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('addresses')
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
                            'Error loading addresses: ${snapshot.error}',
                            style: TextStyle(color: subtitleColor),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Text(
                            'No shipping addresses added yet. Tap "+" on the top right to add one.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: subtitleColor, fontSize: 16),
                          ),
                        ),
                      );
                    }

                    final addresses = snapshot.data!.docs.toList();

                    // Sort items in-memory by 'createdAt' descending (newest first)
                    addresses.sort((a, b) {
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
                      itemCount: addresses.length,
                      itemBuilder: (context, index) {
                        final doc = addresses[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final docId = doc.id;

                        final title = data['title'] ?? 'Address';
                        final address = data['address'] ?? '';
                        final phone = data['phone'] ?? '';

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
                                color: primaryColor.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.location_on, color: primaryColor),
                            ),
                            title: Text(
                              title,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: textColor,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(
                                phone.isNotEmpty ? '$address\nPhone: $phone' : address,
                                style: TextStyle(color: subtitleColor, fontSize: 13),
                              ),
                            ),
                            isThreeLine: true,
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
                                        tooltip: 'Edit Address',
                                        onPressed: () => _showAddressDialog(context, docId: docId, initialData: data),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 20,
                                          color: Colors.redAccent,
                                        ),
                                        tooltip: 'Delete Address',
                                        onPressed: () => _deleteAddress(context, docId),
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