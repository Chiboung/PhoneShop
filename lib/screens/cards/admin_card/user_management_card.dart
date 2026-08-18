import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';
import 'package:project_t1/screens/cards/admin_card/user_manage_detail.dart';

class UserManagementCard extends StatefulWidget {
  const UserManagementCard({super.key});

  @override
  State<UserManagementCard> createState() => _UserManagementCardState();
}

class _UserManagementCardState extends State<UserManagementCard> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  bool _isEditingEnabled = false;
  String _searchQuery = '';
  String _selectedRoleFilter = 'all'; // 'all', 'admin', 'customer'

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleUserStatus(BuildContext context, String uid, bool currentStatus) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({'isActive': !currentStatus});
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _deleteUser(BuildContext context, String uid, String name) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Deleted "$name" successfully!')));
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error deleting user: $e')));
    }
  }

  void _showUserFormDialog(BuildContext context, {DocumentSnapshot? existingDoc}) {
    final bool isEditing = existingDoc != null;
    final data = isEditing ? existingDoc.data() as Map<String, dynamic> : null;

    final nameController = TextEditingController(text: data?['displayName'] ?? '');
    final emailController = TextEditingController(text: data?['email'] ?? '');
    String selectedRole = data?['role'] ?? 'customer';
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
                    isEditing ? 'Edit User Role' : 'Add New User',
                    style: TextStyle(color: dialogTextColor, fontWeight: FontWeight.bold),
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!isEditing) ...[
                          TextField(
                            controller: nameController,
                            style: TextStyle(color: dialogTextColor),
                            decoration: InputDecoration(
                              labelText: 'Display Name',
                              labelStyle: TextStyle(color: subtitleColor),
                              border: const OutlineInputBorder(),
                              enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: emailController,
                            style: TextStyle(color: dialogTextColor),
                            decoration: InputDecoration(
                              labelText: 'Email',
                              labelStyle: TextStyle(color: subtitleColor),
                              border: const OutlineInputBorder(),
                              enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!),
                              ),
                            ),
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 12),
                        ] else ...[
                          Text(
                            'Editing role for: ${data?['displayName'] ?? 'User'}',
                            style: TextStyle(color: subtitleColor, fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                        ],
                        Text(
                          'Role',
                          style: TextStyle(color: subtitleColor, fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: CheckboxListTile(
                                title: Text('Customer', style: TextStyle(color: dialogTextColor, fontSize: 13)),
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
                            ),
                            Expanded(
                              child: CheckboxListTile(
                                title: Text('Admin', style: TextStyle(color: dialogTextColor, fontSize: 13)),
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
                        setDialogState(() => isSaving = true);

                        try {
                          if (isEditing) {
                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(existingDoc.id)
                                .update({'role': selectedRole});
                          } else {
                            final name = nameController.text.trim();
                            final email = emailController.text.trim();

                            if (name.isEmpty || email.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Please enter a valid name and email')),
                              );
                              setDialogState(() => isSaving = false);
                              return;
                            }

                            final Map<String, dynamic> userData = {
                              'displayName': name,
                              'email': email,
                              'role': selectedRole,
                              'isActive': true,
                              'createdAt': FieldValue.serverTimestamp(),
                              'photoUrl': '',
                            };
                            await FirebaseFirestore.instance.collection('users').add(userData);
                          }

                          if (context.mounted) {
                            Navigator.pop(dialogContext);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(isEditing ? 'User role updated successfully!' : 'User added successfully!')),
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

  void _showDeleteConfirmDialog(BuildContext context, String uid, String name, bool isDarkMode) {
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
              _deleteUser(context, uid, name);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, bool isDarkMode, Color textColor) {
    final bool isSelected = _selectedRoleFilter == value;
    const primaryColor = AppColors.bgColor;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: primaryColor,
      backgroundColor: isDarkMode ? AppColors.darkCard : Colors.grey[200],
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : textColor,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedRoleFilter = value;
          });
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final bgColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final cardColor = isDarkMode ? AppColors.darkCard : Colors.white;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];
        const primaryColor = AppColors.bgColor;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            backgroundColor: bgColor,
            title: Text('User Management', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
            centerTitle: true,
            elevation: 0,
            iconTheme: IconThemeData(color: textColor),
            actions: [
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
          body: Column(
            children: [
              // Search Bar & Filter Chips Section
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(color: textColor),
                  decoration: InputDecoration(
                    hintText: 'Search by name or email...',
                    hintStyle: TextStyle(color: subtitleColor),
                    prefixIcon: Icon(Icons.search, color: subtitleColor),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, color: subtitleColor),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: cardColor,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: isDarkMode ? Colors.grey[800]! : Colors.grey[200]!),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Text('Filter:', style: TextStyle(color: subtitleColor, fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(width: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        _buildFilterChip('All', 'all', isDarkMode, textColor),
                        _buildFilterChip('Admin', 'admin', isDarkMode, textColor),
                        _buildFilterChip('Customer', 'customer', isDarkMode, textColor),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: primaryColor));
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Text(
                            'No users available right now.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: subtitleColor, fontSize: 16),
                          ),
                        ),
                      );
                    }

                    // Filter users locally by role and search query (name or email)
                    final users = snapshot.data!.docs.where((doc) {
                      final userData = doc.data() as Map<String, dynamic>;
                      final name = (userData['displayName'] ?? '').toString().toLowerCase();
                      final email = (userData['email'] ?? '').toString().toLowerCase();
                      final role = (userData['role'] ?? 'customer').toString().toLowerCase();

                      final matchesSearch = name.contains(_searchQuery) || email.contains(_searchQuery);
                      final matchesRole = _selectedRoleFilter == 'all' || role == _selectedRoleFilter;

                      return matchesSearch && matchesRole;
                    }).toList();

                    if (users.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Text(
                            'No users found matching your criteria.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: subtitleColor, fontSize: 16),
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      itemCount: users.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final doc = users[index];
                        final userData = doc.data() as Map<String, dynamic>;
                        final uid = doc.id;
                        final name = userData['displayName'] ?? 'No Name';
                        final email = userData['email'] ?? 'No Email';
                        final role = userData['role'] ?? 'customer';
                        final photoUrl = userData['photoUrl'] ?? '';
                        final isActive = userData['isActive'] ?? true;
                        final isAdmin = role == 'admin';

                        final roleBgColor = isAdmin ? Colors.purple.withOpacity(0.15) : Colors.blue.withOpacity(0.15);
                        final roleTextColor = isAdmin ? Colors.purpleAccent : Colors.blueAccent;

                        return Container(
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
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => UserManagementDetailScreen(userDoc: doc),
                                ),
                              );
                            },
                            leading: CircleAvatar(
                              backgroundColor: primaryColor.withOpacity(0.2),
                              backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                              child: photoUrl.isEmpty ? Text(name[0].toUpperCase(), style: const TextStyle(color: primaryColor)) : null,
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    name,
                                    style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: roleBgColor,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    role.toUpperCase(),
                                    style: TextStyle(color: roleTextColor, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text.rich(
                                TextSpan(
                                  text: '$email • Status: ',
                                  style: TextStyle(fontSize: 12, color: subtitleColor),
                                  children: [
                                    TextSpan(
                                      text: isActive ? 'Active' : 'Disabled',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isActive ? Colors.green : Colors.red,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            trailing: _isEditingEnabled
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (!isActive)
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 20,
                                            color: Colors.redAccent,
                                          ),
                                          tooltip: 'Delete User',
                                          onPressed: () => _showDeleteConfirmDialog(context, uid, name, isDarkMode),
                                        ),
                                      IconButton(
                                        icon: Icon(
                                          isActive ? Icons.check_circle_outline : Icons.block,
                                          size: 20,
                                          color: isActive ? Colors.green : Colors.red,
                                        ),
                                        tooltip: isActive ? 'Disable User' : 'Enable User',
                                        onPressed: () => _toggleUserStatus(context, uid, isActive),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 20,
                                          color: Colors.orangeAccent,
                                        ),
                                        tooltip: 'Edit User Role',
                                        onPressed: () => _showUserFormDialog(context, existingDoc: doc),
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
              ),
            ],
          ),
        );
      },
    );
  }
}