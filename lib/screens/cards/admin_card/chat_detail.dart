import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';

class AdminChatDetailScreen extends StatefulWidget {
  final String userId;
  final String userEmail;

  const AdminChatDetailScreen({
    super.key,
    required this.userId,
    required this.userEmail,
  });

  @override
  State<AdminChatDetailScreen> createState() => _AdminChatDetailScreenState();
}

class _AdminChatDetailScreenState extends State<AdminChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final User? adminUser = FirebaseAuth.instance.currentUser;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    final String text = _messageController.text.trim();
    if (text.isEmpty || adminUser == null) return;

    _messageController.clear();

    try {
      final messageRef = FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.userId)
          .collection('messages');

      // Add admin message
      await messageRef.add({
        'senderId': adminUser!.uid,
        'senderEmail': adminUser!.email ?? 'Admin',
        'message': text,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Update parent chat summary metadata
      await FirebaseFirestore.instance.collection('chats').doc(widget.userId).set({
        'lastMessage': 'Admin: $text',
        'lastMessageTime': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sending reply: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final backgroundColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        const primaryColor = AppColors.bgColor;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chat with User',
                  style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  widget.userEmail,
                  style: TextStyle(color: isDarkMode ? Colors.grey[400] : Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
            iconTheme: IconThemeData(color: textColor),
          ),
          body: Column(
            children: [
              // Message list stream
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('chats')
                      .doc(widget.userId)
                      .collection('messages')
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text('No messages found in this chat.'));
                    }

                    final docs = snapshot.data!.docs;

                    return ListView.builder(
                      reverse: true,
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        final senderId = data['senderId'] ?? '';
                        final isAdmin = senderId == adminUser?.uid;
                        final messageText = data['message'] ?? '';

                        return Align(
                          alignment: isAdmin ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: isAdmin ? primaryColor : (isDarkMode ? Colors.grey[800] : Colors.grey[300]),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.75,
                            ),
                            child: Text(
                              messageText,
                              style: TextStyle(
                                color: isAdmin ? Colors.white : textColor,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              // Bottom Input Bar
              Container(
                padding: const EdgeInsets.all(8.0),
                color: isDarkMode ? AppColors.darkCard : Colors.white,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                          hintText: 'Type your reply...',
                          hintStyle: TextStyle(color: isDarkMode ? Colors.grey[500] : Colors.grey[400]),
                          filled: true,
                          fillColor: isDarkMode ? Colors.grey[850] : Colors.grey[100],
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onSubmitted: (_) => _sendReply(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      backgroundColor: primaryColor,
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white, size: 18),
                        onPressed: _sendReply,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}