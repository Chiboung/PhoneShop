import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
// Import your app colors and notifier here
import 'package:project_t1/config/app_colors.dart'; 

class UserManagementCard extends StatelessWidget {
  const UserManagementCard({super.key});

  Future<void> _updateUserRole(BuildContext context, String uid, String currentRole) async {
    final newRole = currentRole == 'admin' ? 'customer' : 'admin';
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({'role': newRole});
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _toggleUserStatus(BuildContext context, String uid, bool currentStatus) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({'isActive': !currentStatus});
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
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
        const primaryColor = Color(0xFFFF4D6D);

        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            backgroundColor: bgColor,
            title: Text('User Management', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
            centerTitle: true,
            iconTheme: IconThemeData(color: textColor),
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: primaryColor));
              }

              final users = snapshot.data?.docs ?? [];
              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: users.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final userData = users[index].data() as Map<String, dynamic>;
                  final uid = users[index].id;
                  final name = userData['displayName'] ?? 'No Name';
                  final email = userData['email'] ?? 'No Email';
                  final role = userData['role'] ?? 'customer';
                  final photoUrl = userData['photoUrl'] ?? '';
                  final isActive = userData['isActive'] ?? true;
                  final isAdmin = role == 'admin';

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
                      leading: CircleAvatar(
                        backgroundColor: primaryColor.withOpacity(0.2),
                        backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                        child: photoUrl.isEmpty ? Text(name[0].toUpperCase(), style: const TextStyle(color: primaryColor)) : null,
                      ),
                      title: Row(
                        children: [
                          Expanded(child: Text(name, style: TextStyle(fontWeight: FontWeight.bold, color: textColor))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isAdmin ? primaryColor.withOpacity(0.2) : Colors.blue.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(role.toUpperCase(), style: TextStyle(color: isAdmin ? primaryColor : Colors.blue, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      subtitle: Text(email, style: TextStyle(fontSize: 12, color: subtitleColor)),
                      trailing: PopupMenuButton<String>(
                        color: cardColor, // Set popup menu background to card color
                        icon: Icon(Icons.more_vert, color: subtitleColor),
                        onSelected: (value) {
                          if (value == 'role') _showRoleDialog(context, uid, name, role, isDarkMode);
                          else _toggleUserStatus(context, uid, isActive);
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(value: 'role', child: Text(isAdmin ? 'Make Customer' : 'Make Admin', style: TextStyle(color: textColor))),
                          PopupMenuItem(value: 'status', child: Text(isActive ? 'Disable User' : 'Enable User', style: TextStyle(color: textColor))),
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

  void _showRoleDialog(BuildContext context, String uid, String name, String currentRole, bool isDarkMode) {
    final targetRole = currentRole == 'admin' ? 'Customer' : 'Admin';
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDarkMode ? AppColors.darkCard : Colors.white,
        title: Text('Change Role', style: TextStyle(color: isDarkMode ? Colors.white : Colors.black)),
        content: Text('Change "$name" to $targetRole?', style: TextStyle(color: isDarkMode ? Colors.grey[300] : Colors.black54)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _updateUserRole(context, uid, currentRole);
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}