import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:project_t1/config/app_colors.dart';

class UserManagementDetailScreen extends StatefulWidget {
  final DocumentSnapshot userDoc;

  const UserManagementDetailScreen({super.key, required this.userDoc});

  @override
  State<UserManagementDetailScreen> createState() => _UserManagementDetailScreenState();
}

class _UserManagementDetailScreenState extends State<UserManagementDetailScreen> {
  bool _isUpdating = false;
  bool _isEditing = false; // Tracks if edit mode is active

  Future<void> _updateUserData(BuildContext context, Map<String, dynamic> dataToUpdate, String successMessage) async {
    setState(() => _isUpdating = true);
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userDoc.id)
          .update(dataToUpdate);

      if (context.mounted) {
        EasyLoading.showSuccess(successMessage);
      }
    } catch (e) {
      if (context.mounted) {
        EasyLoading.showError('Error: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  Future<void> _deleteUser(BuildContext context, String name) async {
    setState(() => _isUpdating = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(widget.userDoc.id).delete();
      if (context.mounted) {
        EasyLoading.showSuccess('Deleted "$name" successfully!');
        Navigator.pop(context); // Go back to management screen after deletion
      }
    } catch (e) {
      if (context.mounted) {
        EasyLoading.showError('Error deleting user: $e');
        setState(() => _isUpdating = false);
      }
    }
  }

  void _showChangeRoleDialog(BuildContext context, String currentRole, bool isDarkMode) {
    String selectedRole = currentRole;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final dialogBgColor = isDarkMode ? AppColors.darkCard : Colors.white;
            final dialogTextColor = isDarkMode ? Colors.white : Colors.black87;
            final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];
            const primaryColor = AppColors.bgColor;

            return AlertDialog(
              backgroundColor: dialogBgColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: Text(
                'Change User Role',
                style: TextStyle(color: dialogTextColor, fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select a new role for this user:',
                    style: TextStyle(color: subtitleColor, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    title: Text('Customer', style: TextStyle(color: dialogTextColor, fontSize: 14)),
                    value: selectedRole == 'customer',
                    activeColor: primaryColor,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (val) {
                      if (val == true) {
                        setDialogState(() => selectedRole = 'customer');
                      }
                    },
                  ),
                  CheckboxListTile(
                    title: Text('Admin', style: TextStyle(color: dialogTextColor, fontSize: 14)),
                    value: selectedRole == 'admin',
                    activeColor: primaryColor,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (val) {
                      if (val == true) {
                        setDialogState(() => selectedRole = 'admin');
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text('Cancel', style: TextStyle(color: subtitleColor)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _updateUserData(context, {'role': selectedRole}, 'User role updated to $selectedRole successfully!');
                  },
                  child: const Text('Save', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showDeleteConfirmDialog(BuildContext context, String name, bool isDarkMode) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDarkMode ? AppColors.darkCard : Colors.white,
        title: Text('Delete User', style: TextStyle(color: isDarkMode ? Colors.white : Colors.black)),
        content: Text('Are you sure you want to delete "$name"?', style: TextStyle(color: isDarkMode ? Colors.grey[300] : Colors.black54)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              _deleteUser(context, name);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userDoc.id)
          .snapshots(),
      builder: (context, userSnapshot) {
        final currentDoc = userSnapshot.hasData && userSnapshot.data!.exists 
            ? userSnapshot.data! 
            : widget.userDoc;

        final userData = currentDoc.data() as Map<String, dynamic>? ?? {};
        final bool isActive = userData['isActive'] == true;
        final name = userData['displayName'] ?? userData['name'] ?? 'User';
        final userId = widget.userDoc.id;

        // Dynamically compute orders, phone number, and address if not explicitly inside the user doc
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('orders')
              .where('userId', isEqualTo: userId)
              .snapshots(),
          builder: (context, orderSnapshot) {
            int calculatedTotalOrders = 0;
            double calculatedTotalAmount = 0.0;
            String? latestPhone;
            String? latestAddress;

            if (orderSnapshot.hasData) {
              final orders = orderSnapshot.data!.docs;
              calculatedTotalOrders = orders.length;

              for (var doc in orders) {
                final orderData = doc.data() as Map<String, dynamic>;
                
                // Accumulate total amount
                final num rawTotal = orderData['totalPrice'] ?? orderData['totalAmount'] ?? 0;
                calculatedTotalAmount += rawTotal.toDouble();

                // Extract phone if available from order or embedded details
                if (latestPhone == null || latestPhone == 'N/A') {
                  latestPhone = orderData['customerPhone'] ?? orderData['phone'] ?? orderData['phoneNumber'];
                }

                // Extract address if available
                if (latestAddress == null || latestAddress == 'N/A') {
                  latestAddress = orderData['shippingAddress'] ?? orderData['address'];
                }
              }
            }

            // Fallback to addresses collection or user doc fields if phone/address are still missing
            return FutureBuilder<DocumentSnapshot?>(
              future: _fetchExtraDetailsIfNeeded(userId, latestPhone, latestAddress),
              builder: (context, extraSnapshot) {
                final extraData = extraSnapshot.data?.data() as Map<String, dynamic>?;

                final String phoneNumber = userData['phoneNumber'] ?? 
                    userData['phone'] ?? 
                    latestPhone ?? 
                    extraData?['phone'] ?? 
                    'N/A';

                final String address = userData['address'] ?? 
                    userData['shippingAddress'] ?? 
                    latestAddress ?? 
                    extraData?['address'] ?? 
                    'N/A';

                final int totalOrders = userData['totalOrders'] ?? calculatedTotalOrders;
                final num rawTotalAmount = userData['totalAmount'] ?? userData['totalPrice'] ?? calculatedTotalAmount;
                final double totalAmount = rawTotalAmount.toDouble();

                return ValueListenableBuilder<bool>(
                  valueListenable: appDarkModeNotifier,
                  builder: (context, isDarkMode, child) {
                    final bgColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
                    final textColor = isDarkMode ? Colors.white : Colors.black87;

                    return Scaffold(
                      backgroundColor: bgColor,
                      appBar: AppBar(
                        backgroundColor: bgColor,
                        title: Text(
                          'User Profile',
                          style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                        ),
                        centerTitle: true,
                        elevation: 0,
                        iconTheme: IconThemeData(color: textColor),
                        actions: [
                          // Edit Button on top right of AppBar
                          IconButton(
                            icon: Icon(_isEditing ? Icons.close : Icons.edit),
                            onPressed: () {
                              setState(() {
                                _isEditing = !_isEditing;
                              });
                            },
                            tooltip: _isEditing ? 'Cancel Edit' : 'Edit',
                          ),
                        ],
                      ),
                      body: SingleChildScrollView(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            _UserHeaderSection(
                              userDoc: currentDoc, 
                              isDarkMode: isDarkMode,
                              isEditing: _isEditing, // Pass edit mode state
                              onChangRolePressed: () {
                                final currentRole = userData['role'] ?? 'customer';
                                _showChangeRoleDialog(context, currentRole, isDarkMode);
                              },
                              onToggleStatusPressed: () {
                                _updateUserData(
                                  context, 
                                  {'isActive': !isActive}, 
                                  isActive ? 'User disabled successfully!' : 'User enabled successfully!',
                                );
                              },
                              onDeletePressed: () {
                                _showDeleteConfirmDialog(context, name, isDarkMode);
                              },
                              isUpdating: _isUpdating,
                            ),
                            const SizedBox(height: 24),
                            _UserAccountInfoSection(
                              userDoc: currentDoc, 
                              isDarkMode: isDarkMode,
                              phoneNumber: phoneNumber,
                              address: address,
                              totalOrders: totalOrders.toString(),
                              totalAmount: totalAmount,
                            ),
                          ],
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
    );
  }

  Future<DocumentSnapshot?> _fetchExtraDetailsIfNeeded(String userId, String? phone, String? address) async {
    if (phone != null && address != null) return null;
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      return userDoc;
    } catch (_) {
      return null;
    }
  }
}

class _UserHeaderSection extends StatelessWidget {
  final DocumentSnapshot userDoc;
  final bool isDarkMode;
  final bool isEditing; // Edit mode state
  final VoidCallback onChangRolePressed;
  final VoidCallback onToggleStatusPressed;
  final VoidCallback onDeletePressed;
  final bool isUpdating;

  const _UserHeaderSection({
    required this.userDoc,
    required this.isDarkMode,
    required this.isEditing,
    required this.onChangRolePressed,
    required this.onToggleStatusPressed,
    required this.onDeletePressed,
    required this.isUpdating,
  });

  @override
  Widget build(BuildContext context) {
    final userData = userDoc.data() as Map<String, dynamic>;
    final name = userData['displayName'] ?? userData['name'] ?? 'No Name';
    final email = userData['email'] ?? 'No Email';
    final role = userData['role'] ?? 'customer';
    final photoUrl = userData['photoUrl'] ?? '';
    final bool isActive = userData['isActive'] == true;
    final isAdmin = role == 'admin';

    final textColor = isDarkMode ? Colors.white : Colors.black87;
    final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];
    const primaryColor = AppColors.bgColor;

    return Center(
      child: Column(
        children: [
          CircleAvatar(
            radius: 48,
            backgroundColor: primaryColor.withOpacity(0.2),
            backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
            child: photoUrl.isEmpty
                ? Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      color: primaryColor,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 16),
          Text(
            name,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            email,
            style: TextStyle(fontSize: 14, color: subtitleColor),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isAdmin
                  ? primaryColor.withOpacity(0.2)
                  : Colors.blue.withOpacity(0.2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              role.toUpperCase(),
              style: TextStyle(
                color: isAdmin ? primaryColor : Colors.blue,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (isEditing) ...[
                OutlinedButton.icon(
                  onPressed: isUpdating ? null : onChangRolePressed,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                  ),
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Change Role'),
                ),
                OutlinedButton.icon(
                  onPressed: isUpdating ? null : onToggleStatusPressed,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: isActive ? Colors.red : Colors.green),
                    foregroundColor: isActive ? Colors.red : Colors.green,
                  ),
                  icon: Icon(isActive ? Icons.block : Icons.check_circle_outline, size: 16),
                  label: Text(isActive ? 'Disable User' : 'Enable User'),
                ),
              ],
              if (!isActive)
                ElevatedButton.icon(
                  onPressed: isUpdating ? null : onDeletePressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Delete User'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UserAccountInfoSection extends StatelessWidget {
  final DocumentSnapshot userDoc;
  final bool isDarkMode;
  final String phoneNumber;
  final String address;
  final String totalOrders;
  final double totalAmount;

  const _UserAccountInfoSection({
    required this.userDoc,
    required this.isDarkMode,
    required this.phoneNumber,
    required this.address,
    required this.totalOrders,
    required this.totalAmount,
  });

  @override
  Widget build(BuildContext context) {
    final userData = userDoc.data() as Map<String, dynamic>;
    final bool isActive = userData['isActive'] == true;
    final createdAt = userData['createdAt'] as Timestamp?;

    final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;
    final textColor = isDarkMode ? Colors.white : Colors.black87;
    final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDarkMode ? 0.2 : 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Account Information',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const Divider(height: 20),
          _DetailRow(
            label: 'User ID',
            value: userDoc.id,
            valueColor: textColor,
            labelColor: subtitleColor!,
          ),
          const SizedBox(height: 12),
          _DetailRow(
            label: 'Phone Number',
            value: phoneNumber,
            valueColor: textColor,
            labelColor: subtitleColor,
          ),
          const SizedBox(height: 12),
          _DetailRow(
            label: 'Address',
            value: address,
            valueColor: textColor,
            labelColor: subtitleColor,
          ),
          const SizedBox(height: 12),
          _DetailRow(
            label: 'Total Orders',
            value: totalOrders,
            valueColor: textColor,
            labelColor: subtitleColor,
          ),
          const SizedBox(height: 12),
          _DetailRow(
            label: 'Total Amount',
            value: '\$${totalAmount.toStringAsFixed(2)}',
            valueColor: textColor,
            labelColor: subtitleColor,
            isBoldValue: true,
          ),
          const SizedBox(height: 12),
          _DetailRow(
            label: 'Status',
            value: isActive ? 'Active' : 'Disabled',
            valueColor: isActive ? Colors.green : Colors.red,
            labelColor: subtitleColor,
            isBoldValue: true,
          ),
          if (createdAt != null) ...[
            const SizedBox(height: 12),
            _DetailRow(
              label: 'Created At',
              value: createdAt.toDate().toLocal().toString().split('.').first,
              valueColor: textColor,
              labelColor: subtitleColor,
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color labelColor;
  final bool isBoldValue;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.labelColor,
    this.isBoldValue = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: labelColor, fontSize: 14)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: valueColor,
              fontSize: 14,
              fontWeight: isBoldValue ? FontWeight.bold : FontWeight.normal,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}