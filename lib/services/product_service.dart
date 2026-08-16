import 'package:cloud_firestore/cloud_firestore.dart';

class ProductService {
  final CollectionReference _productsRef =
      FirebaseFirestore.instance.collection('products');

  // អនុគមន៍បន្ថែមទំនិញថ្មីចូល Firebase
  Future<void> addProduct({
    required String name,
    required String category,
    required double price,
    required String imageUrl,
    required int sold,
    required int discount,
    required bool freeShipping,
  }) async {
    try {
      await _productsRef.add({
        'name': name,
        'category': category,
        'price': price,
        'imageUrl': imageUrl,
        'sold': sold,
        'discount': discount,
        'freeShipping': freeShipping,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }
}