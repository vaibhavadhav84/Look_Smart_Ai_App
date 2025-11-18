// lib/controller/shop_product_controller.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:advisor_app/model/shopmodel.dart';
import 'dart:developer';

class ShopProductController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Load all products for a specific shop
  Future<Map<String, List<Shopmodel>>> loadShopProducts(String shopId) async {
    try {
      log('Loading products for shop: $shopId');

      final snap = await _firestore
          .collection('shops')
          .doc(shopId)
          .collection('products')
          .orderBy('createdAt', descending: true)
          .get();

      final products = snap.docs
          .map((doc) => Shopmodel.fromFirestore(doc.data(), doc.id))
          .toList();

      // Group products by category
      final Map<String, List<Shopmodel>> grouped = {};
      final Set<String> categorySet = {'All'};

      for (var product in products) {
        final category = product.itemType.isNotEmpty
            ? product.itemType
            : 'Uncategorized';
        grouped.putIfAbsent(category, () => []).add(product);
        categorySet.add(category);
      }

      log(
        'Loaded ${products.length} products in ${categorySet.length - 1} categories',
      );
      return grouped;
    } catch (e) {
      log('Error loading shop products: $e');
      return {};
    }
  }

  /// Add product to user's favorites
  Future<String> addToFavorites(Shopmodel product) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return 'Please sign in to add favorites';

      await _firestore
          .collection('users')
          .doc(uid)
          .collection('favorites')
          .doc(product.id)
          .set(product.toFirestore());

      return 'Added to favorites!';
    } catch (e) {
      return 'Failed to add to favorites: $e';
    }
  }

  /// Add product to user's cart
  Future<String> addToCart(Shopmodel product, {int quantity = 1}) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return 'Please sign in to add to cart';

      final cartData = product.toFirestore();
      cartData['quantity'] = quantity;
      cartData['addedAt'] = FieldValue.serverTimestamp();

      await _firestore
          .collection('carts')
          .doc(uid)
          .collection('items')
          .add(cartData);

      return 'Added to cart!';
    } catch (e) {
      return 'Failed to add to cart: $e';
    }
  }

  /// Check if product is in favorites
  Future<bool> isProductFavorite(String productId) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return false;

      final doc = await _firestore
          .collection('users')
          .doc(uid)
          .collection('favorites')
          .doc(productId)
          .get();

      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  /// Remove from favorites
  Future<String> removeFromFavorites(String productId) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return 'Please sign in';

      await _firestore
          .collection('users')
          .doc(uid)
          .collection('favorites')
          .doc(productId)
          .delete();

      return 'Removed from favorites!';
    } catch (e) {
      return 'Failed to remove from favorites: $e';
    }
  }

  /// Get shop statistics
  Future<Map<String, dynamic>> getShopStats(String shopId) async {
    try {
      final productsCount = await _firestore
          .collection('shops')
          .doc(shopId)
          .collection('products')
          .get();

      // You can add more stats like followers, orders, etc.
      return {
        'totalProducts': productsCount.docs.length,
        'followers': '2.5K', // Mock data
        'rating': '4.8', // Mock data
        'totalOrders': '500+', // Mock data
      };
    } catch (e) {
      return {
        'totalProducts': 0,
        'followers': '0',
        'rating': '0.0',
        'totalOrders': '0',
      };
    }
  }

  /// Filter products by search query
  List<Shopmodel> filterProducts(List<Shopmodel> products, String searchQuery) {
    if (searchQuery.isEmpty) return products;

    return products.where((product) {
      return product.itemBrand.toLowerCase().contains(
            searchQuery.toLowerCase(),
          ) ||
          product.itemDescription.toLowerCase().contains(
            searchQuery.toLowerCase(),
          ) ||
          product.itemType.toLowerCase().contains(searchQuery.toLowerCase());
    }).toList();
  }

  /// Filter products by price range
  List<Shopmodel> filterByPrice(List<Shopmodel> products, String priceRange) {
    if (priceRange == 'All') return products;

    return products.where((product) {
      final price = double.tryParse(product.itemPrice) ?? 0;

      switch (priceRange) {
        case 'Below ₹500':
          return price < 500;
        case '₹500 - ₹1000':
          return price >= 500 && price <= 1000;
        case '₹1000 - ₹2000':
          return price >= 1000 && price <= 2000;
        case 'Above ₹2000':
          return price > 2000;
        default:
          return true;
      }
    }).toList();
  }
}
