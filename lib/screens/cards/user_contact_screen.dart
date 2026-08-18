import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project_t1/config/app_colors.dart';

class UserChatScreen extends StatefulWidget {
  const UserChatScreen({super.key});

  @override
  State<UserChatScreen> createState() => _UserChatScreenState();
}

class _UserChatScreenState extends State<UserChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final User? currentUser = FirebaseAuth.instance.currentUser;
  
  String? _editingMessageId; 
  bool _isComposing = false;

  // FIXED: Logic now handles ID before clearing it
  Future<void> _submitMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || currentUser == null) return;

    final docRef = FirebaseFirestore.instance.collection('chats').doc(currentUser!.uid);
    final messageRef = docRef.collection('messages');

    // Store ID in local variable before clearing state
    final idToEdit = _editingMessageId;

    if (idToEdit != null) {
      // Edit Mode
      await messageRef.doc(idToEdit).update({
        'message': text,
        'isEdited': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      // Send Mode
      await messageRef.add({
        'senderId': currentUser!.uid,
        'message': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await docRef.set({'lastMessage': text, 'lastMessageTime': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    }

    // Reset UI state after processing
    _messageController.clear();
    setState(() { 
      _isComposing = false; 
      _editingMessageId = null; 
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkModeNotifier,
      builder: (context, isDarkMode, _) {
        final bgColor = isDarkMode ? AppColors.darkBg : AppColors.bgmain;
        
        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            backgroundColor: bgColor, 
            title: Text('Support', style: TextStyle(color: isDarkMode ? Colors.white : Colors.black87)),
            iconTheme: IconThemeData(color: isDarkMode ? Colors.white : Colors.black87),
          ),
          body: Column(
            children: [
              Expanded(
                child: _MessageList(
                  isDarkMode: isDarkMode, 
                  onEdit: (id, text) {
                    setState(() { 
                      _editingMessageId = id; 
                      _messageController.text = text; 
                      _isComposing = true; 
                    });
                  }
                )
              ),
              if (_editingMessageId != null) 
                _EditingBanner(onCancel: () => setState(() { _editingMessageId = null; _messageController.clear(); _isComposing = false; })),
              
              _InputArea(
                controller: _messageController, 
                isComposing: _isComposing, 
                isEditing: _editingMessageId != null, 
                onChanged: (v) => setState(() => _isComposing = v.trim().isNotEmpty), 
                onSend: _submitMessage, 
                isDarkMode: isDarkMode
              ),
            ],
          ),
        );
      },
    );
  }
}

// Sub-widgets for cleanliness
class _EditingBanner extends StatelessWidget {
  final VoidCallback onCancel;
  const _EditingBanner({required this.onCancel});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    color: const Color(0xFFE5D3B3),
    child: Row(children: [const Text("Editing mode"), const Spacer(), TextButton(onPressed: onCancel, child: const Text("Cancel"))]),
  );
}

class _InputArea extends StatelessWidget {
  final TextEditingController controller;
  final bool isComposing, isEditing, isDarkMode;
  final Function(String) onChanged;
  final VoidCallback onSend;

  const _InputArea({required this.controller, required this.isComposing, required this.isEditing, required this.onChanged, required this.onSend, required this.isDarkMode});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(color: isDarkMode ? AppColors.darkCard : Colors.white),
    child: Row(children: [
      Expanded(child: TextField(controller: controller, onChanged: onChanged, decoration: InputDecoration(hintText: "Message...", filled: true, fillColor: isDarkMode ? Colors.grey[850] : Colors.grey[100], border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none)))),
      if (isComposing) IconButton(icon: Icon(isEditing ? Icons.check : Icons.send, color: Colors.blue), onPressed: onSend),
    ]),
  );
}

class _MessageList extends StatelessWidget {
  final bool isDarkMode;
  final Function(String, String) onEdit;
  const _MessageList({required this.isDarkMode, required this.onEdit});

  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot>(
    stream: FirebaseFirestore.instance.collection('chats').doc(FirebaseAuth.instance.currentUser?.uid).collection('messages').orderBy('createdAt', descending: true).snapshots(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final docs = snapshot.data!.docs;
      return ListView.builder(
        reverse: true,
        itemCount: docs.length,
        itemBuilder: (context, i) {
          final doc = docs[i];
          final data = doc.data() as Map<String, dynamic>;
          final isMe = data['senderId'] == FirebaseAuth.instance.currentUser?.uid;
          return GestureDetector(
            onLongPress: isMe ? () => showModalBottomSheet(context: context, builder: (_) => Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(leading: const Icon(Icons.edit), title: const Text("Edit"), onTap: () { Navigator.pop(context); onEdit(doc.id, data['message']); }),
              ListTile(leading: const Icon(Icons.delete), title: const Text("Delete"), onTap: () { doc.reference.delete(); Navigator.pop(context); }),
            ])) : null,
            child: Align(alignment: isMe ? Alignment.centerRight : Alignment.centerLeft, child: Container(margin: const EdgeInsets.all(8), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: isMe ? AppColors.bgColor : (isDarkMode ? Colors.grey[800] : Colors.grey[300]), borderRadius: BorderRadius.circular(20)), child: Text(data['message']))),
          );
        },
      );
    },
  );
}