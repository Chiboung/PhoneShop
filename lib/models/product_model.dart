class ProductModel {
  final String id;
  final String name;
  final String category; // Added category field
  final double price;
  final String imageUrl;
  final int sold;
  final int discount;
  final bool freeShipping;

  ProductModel({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.imageUrl,
    required this.sold,
    required this.discount,
    required this.freeShipping,
  });

  factory ProductModel.fromMap(Map<String, dynamic> data, String documentId) {
    return ProductModel(
      id: documentId,
      name: data['name'] ?? '',
      category: data['category'] ?? 'All',
      price: (data['price'] ?? 0).toDouble(),
      imageUrl: data['imageUrl'] ?? '',
      sold: data['sold'] ?? 0,
      discount: data['discount'] ?? 0,
      freeShipping: data['freeShipping'] ?? false,
    );
  }

}