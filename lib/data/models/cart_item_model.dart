// Cart Item Model

class CartItem {
  final String id;
  final String name;
  final String category;
  final double price;
  int quantity;
  final String imageUrl;
  final String productId;
  final String shopId; // ✅ Added field

  CartItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.quantity,
    required this.imageUrl,
    required this.productId,
    required this.shopId, // ✅ Added parameter
  });

  // ✅ Convert to Firebase format
  Map<String, dynamic> toFirestore() {
    return {
      'productId': productId,
      'itemBrand': name,
      'itemType': category,
      'itemPrice': price.toString(),
      'quantity': quantity,
      'itemImagePath': imageUrl,
      'shopId': shopId, // ✅ Add this line
    };
  }

  // ✅ Create from Firebase document
  factory CartItem.fromFirestore(Map<String, dynamic> data, String docId) {
    return CartItem(
      id: docId,
      name: data['itemBrand'] ?? data['name'] ?? 'Product',
      category: data['itemType'] ?? 'Category',
      price: double.tryParse(data['itemPrice']?.toString() ?? '0') ?? 0.0,
      quantity: data['quantity'] ?? 1,
      imageUrl: data['itemImagePath'] ?? '',
      productId: data['productId'] ?? docId,
      shopId: data['shopId'] ?? '', // ✅ Safe fallback
    );
  }
}
