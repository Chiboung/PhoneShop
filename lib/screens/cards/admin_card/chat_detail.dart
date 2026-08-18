import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';

class AdminChatDetailScreen extends StatefulWidget {
  final String userId;
  final String userEmail;

  const AdminChatDetailScreen({super.key, required this.userId, required this.userEmail});

  @override
  State<AdminChatDetailScreen> createState() => _AdminChatDetailScreenState();
}

class _AdminChatDetailScreenState extends State<AdminChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final User? adminUser = FirebaseAuth.instance.currentUser;
  
  String? _editingMessageId;
  bool _isComposing = false;

  Future<void> _submitMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || adminUser == null) return;

    final messageRef = FirebaseFirestore.instance.collection('chats').doc(widget.userId).collection('messages');
    _messageController.clear();
    setState(() { _isComposing = false; _editingMessageId = null; });

    if (_editingMessageId != null) {
      await messageRef.doc(_editingMessageId).update({
        'message': text,
        'isEdited': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      await messageRef.add({
        'senderId': adminUser!.uid,
        'senderEmail': adminUser!.email ?? 'Admin',
        'message': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await FirebaseFirestore.instance.collection('chats').doc(widget.userId).set({
        'lastMessage': 'Admin: $text',
        'lastMessageTime': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  void _startEditing(String id, String text, Timestamp createdAt) {
    final duration = DateTime.now().difference(createdAt.toDate());
    if (duration.inMinutes >= 10) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Cannot edit messages older than 10 minutes.")));
      return;
    }
    setState(() { _editingMessageId = id; _messageController.text = text; _isComposing = true; });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, child) {
        final bgColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        final textColor = isDarkMode ? Colors.white : Colors.black87;
        final inputBg = isDarkMode ? Colors.grey[850] : Colors.grey[100];

        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            backgroundColor: bgColor,
            elevation: 0,
            title: Text(widget.userEmail, style: TextStyle(color: textColor, fontSize: 16)),
            iconTheme: IconThemeData(color: textColor),
          ),
          body: Column(
            children: [
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('chats').doc(widget.userId).collection('messages').orderBy('createdAt', descending: true).snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final docs = snapshot.data!.docs;
                    return ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        final isAdmin = data['senderId'] == adminUser?.uid;
                        final createdAt = data['createdAt'] as Timestamp? ?? Timestamp.now();
                        
                        return GestureDetector(
                          onLongPress: isAdmin ? () => _startEditing(docs[index].id, data['message'], createdAt) : null,
                          child: Align(
                            alignment: isAdmin ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: isAdmin ? AppColors.bgColor : (isDarkMode ? Colors.grey[800] : Colors.grey[300]),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(data['message'], style: TextStyle(color: isAdmin ? Colors.white : textColor)),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              if (_editingMessageId != null)
                Container(
                  padding: const EdgeInsets.all(8),
                  color: Colors.orange.withOpacity(0.2),
                  child: Row(children: [const Text("Editing mode"), Spacer(), TextButton(onPressed: () => setState(() => _editingMessageId = null), child: const Text("Cancel"))]),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: BoxDecoration(color: isDarkMode ? AppColors.darkCard : Colors.white),
                child: Row(
                  children: [
                    //onButton(icon: Icon(Icons.add, color: textColor), onPressed: () {}),
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        onChanged: (v) => setState(() => _isComposing = v.isNotEmpty),
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                          hintText: "Message...",
                          filled: true,
                          fillColor: inputBg,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    if (_isComposing)
                      IconButton(icon: Icon(_editingMessageId != null ? Icons.check : Icons.send, color: Colors.blue), onPressed: _submitMessage),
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