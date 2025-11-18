// Local CartItem class for this screen
import 'package:cloud_firestore/cloud_firestore.dart';

class ProductCartItem {
  final String id;
  final String productId;
  final String name;
  final String category;
  final double price;
  final int quantity;
  final String imageUrl;
  final String selectedSize;
  final String selectedColor;
  final Map<String, dynamic> customizations;

  ProductCartItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.category,
    required this.price,
    required this.quantity,
    required this.imageUrl,
    required this.selectedSize,
    required this.selectedColor,
    required this.customizations,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'productId': productId,
      'itemBrand': name,
      'itemType': category,
      'itemPrice': price.toString(),
      'quantity': quantity,
      'itemImagePath': imageUrl,
      'selectedSize': selectedSize,
      'selectedColor': selectedColor,
      'customizations': customizations,
      'addedAt': FieldValue.serverTimestamp(),
    };
  }
}
