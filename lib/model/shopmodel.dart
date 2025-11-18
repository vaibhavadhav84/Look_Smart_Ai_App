class Shopmodel {
  String? id; // Firestore document ID
  String? shopId; // ✅ ADDED: Shop ID for orders
  String itemBrand; // brand name
  String itemDescription;
  String itemType; // category/type
  String itemPrice;
  String itemImagePath;

  Shopmodel({
    this.id,
    this.shopId, // ✅ ADDED: Optional shopId parameter
    required this.itemBrand,
    required this.itemDescription,
    required this.itemType,
    required this.itemPrice,
    required this.itemImagePath,
  });

  // From Firestore
  factory Shopmodel.fromFirestore(Map<String, dynamic> doc, String docId) {
    return Shopmodel(
      id: docId,
      shopId: doc['shopId'], // ✅ ADDED: Parse shopId from Firestore
      itemBrand: doc['brand'] ?? doc['name'] ?? '',
      itemDescription: doc['description'] ?? '',
      itemType: doc['category'] ?? doc['type'] ?? '',
      itemPrice: (doc['price'] ?? 0).toString(),
      itemImagePath: doc['image'] ?? doc['itemImagePath'] ?? '',
    );
  }

  // To Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'brand': itemBrand,
      'description': itemDescription,
      'category': itemType,
      'price': double.tryParse(itemPrice) ?? 0,
      'image': itemImagePath,
      'shopId': shopId, // ✅ ADDED: Include shopId in Firestore
      'createdAt': DateTime.now(),
    };
  }

  // From local Map (SQLite or JSON)
  factory Shopmodel.fromMap(Map<String, dynamic> map) {
    return Shopmodel(
      id: map['id']?.toString(),
      shopId: map['shopId'], // ✅ ADDED: Parse shopId from local map
      itemBrand: map['itemBrand'] ?? '',
      itemDescription: map['itemDescription'] ?? '',
      itemType: map['itemType'] ?? '',
      itemPrice: map['itemPrice'] ?? '0',
      itemImagePath: map['itemImagePath'] ?? '',
    );
  }

  // To local Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'shopId': shopId, // ✅ ADDED: Include shopId in local map
      'itemBrand': itemBrand,
      'itemDescription': itemDescription,
      'itemType': itemType,
      'itemPrice': itemPrice,
      'itemImagePath': itemImagePath,
    };
  }
}
