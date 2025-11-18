// lib/controller/shop_dashboard_controller.dart
import 'package:advisor_app/model/shopmodel.dart';
import 'package:advisor_app/model/shop_analytics_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ShopDashboardController {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static String? get currentUserId => _auth.currentUser?.uid;

  // Get shop analytics
  static Stream<ShopAnalytics> getShopAnalytics() {
    if (currentUserId == null) {
      return Stream.value(
        ShopAnalytics(
          productsCount: 0,
          followersCount: 0,
          viewsCount: 0,
          shopName: 'Shop Owner',
          shopImage: '',
          shopLocation: '',
        ),
      );
    }

    return _firestore
        .collection('shops')
        .doc(currentUserId)
        .snapshots()
        .map((doc) => ShopAnalytics.fromMap(doc.data() ?? {}));
  }

  // Get products
  static Future<List<Shopmodel>> getProducts() async {
    if (currentUserId == null) return [];

    final snapshot = await _firestore
        .collection('shops')
        .doc(currentUserId)
        .collection('products')
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      return Shopmodel(
        id: doc.id,
        itemBrand: data['brand'] ?? data['name'] ?? '',
        itemDescription: data['description'] ?? '',
        itemType: data['category'] ?? '',
        itemPrice: data['price']?.toString() ?? '',
        itemImagePath: data['image'] ?? '',
      );
    }).toList();
  }

  // Get followers
  static Stream<List<String>> getFollowers() {
    if (currentUserId == null) return Stream.value([]);

    return _firestore
        .collection('shops')
        .doc(currentUserId)
        .snapshots()
        .map((doc) => List<String>.from(doc.data()?['followers'] ?? []));
  }

  // Format count helper
  static String formatCount(int count) {
    if (count < 1000) return count.toString();
    if (count < 1000000) {
      double value = count / 1000.0;
      String formatted = value.toStringAsFixed(1);
      if (formatted.endsWith('.0')) {
        formatted = formatted.substring(0, formatted.length - 2);
      }
      return '${formatted}K';
    }
    double value = count / 1000000.0;
    String formatted = value.toStringAsFixed(1);
    if (formatted.endsWith('.0')) {
      formatted = formatted.substring(0, formatted.length - 2);
    }
    return '${formatted}M';
  }
}
