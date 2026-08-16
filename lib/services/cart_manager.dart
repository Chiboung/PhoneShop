import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CartManager {
  static final CartManager _instance = CartManager._internal();
  factory CartManager() => _instance;
  CartManager._internal() {
    _initCartListener();
  }

  final ValueNotifier<List<Map<String, dynamic>>> cartNotifier = ValueNotifier([]);
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  void _initCartListener() {
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _fetchCartFromFirestore();
      } else {
        cartNotifier.value = [];
      }
    });
  }

  Future<void> _fetchCartFromFirestore() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final docSnapshot = await _firestore.collection('users').doc(user.uid).get();
      if (docSnapshot.exists && docSnapshot.data()!.containsKey('cart')) {
        final List<dynamic> fetchedCart = docSnapshot.data()!['cart'] ?? [];
        cartNotifier.value = fetchedCart.map((e) => Map<String, dynamic>.from(e)).toList();
      } else {
        cartNotifier.value = [];
      }
    } catch (e) {
      debugPrint('Error fetching cart: $e');
    }
  }

  Future<void> _syncCartToFirestore() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore.collection('users').doc(user.uid).set({
        'cart': cartNotifier.value,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving cart: $e');
    }
  }

  Future<void> addToCart(Map<String, dynamic> item) async {
    final currentList = List<Map<String, dynamic>>.from(cartNotifier.value);
    final index = currentList.indexWhere((element) => element['name'] == item['name']);
    
    if (index >= 0) {
      currentList[index]['quantity'] = (currentList[index]['quantity'] ?? 1) + 1;
    } else {
      final newItem = Map<String, dynamic>.from(item);
      newItem['quantity'] = 1;
      currentList.add(newItem);
    }
    
    cartNotifier.value = currentList;
    await _syncCartToFirestore();
  }

  Future<void> removeFromCart(int index) async {
    final currentList = List<Map<String, dynamic>>.from(cartNotifier.value);
    currentList.removeAt(index);
    
    cartNotifier.value = currentList;
    await _syncCartToFirestore();
  }
  
  Future<void> clearCart() async {
    cartNotifier.value = [];
    await _syncCartToFirestore();
  }
}

final CartManager cartManager = CartManager();