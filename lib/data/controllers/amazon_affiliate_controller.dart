import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:advisor_app/data/models/amazon_affiliate_model.dart';

// Controller for managing Amazon affiliate products in admin panel
class AmazonAffiliateAdminController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Adds new Amazon affiliate product to Firebase
  Future<bool> addAmazonProduct(AmazonAffiliateModel product) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Admin not authenticated');
      }

      // Check if ASIN already exists
      final existingProduct = await _firestore
          .collection('amazon_affiliate_products')
          .where('amazonASIN', isEqualTo: product.amazonASIN)
          .get();

      if (existingProduct.docs.isNotEmpty) {
        throw Exception('Product with this ASIN already exists');
      }

      // Add product to Firebase
      await _firestore
          .collection('amazon_affiliate_products')
          .add(product.toFirestore());

      log(' Amazon product added successfully: ${product.productName}');
      return true;
    } catch (e) {
      log('Error adding Amazon product: $e');
      rethrow;
    }
  } // This function is end

  // Updates existing Amazon affiliate product
  Future<bool> updateAmazonProduct(
    String productId,
    AmazonAffiliateModel product,
  ) async {
    try {
      await _firestore
          .collection('amazon_affiliate_products')
          .doc(productId)
          .update({
            ...product.toFirestore(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

      log(' Amazon product updated successfully: ${product.productName}');
      return true;
    } catch (e) {
      log(' Error updating Amazon product: $e');
      rethrow;
    }
  } // This function is end

  // Deletes Amazon affiliate product from Firebase
  Future<bool> deleteAmazonProduct(String productId) async {
    try {
      await _firestore
          .collection('amazon_affiliate_products')
          .doc(productId)
          .delete();

      log(' Amazon product deleted successfully');
      return true;
    } catch (e) {
      log(' Error deleting Amazon product: $e');
      rethrow;
    }
  } // This function is end

  // Gets all Amazon affiliate products with optional filtering
  Stream<List<AmazonAffiliateModel>> getAllAmazonProducts({
    String? category,
    String? brand,
    bool? isActive,
  }) {
    Query query = _firestore
        .collection('amazon_affiliate_products')
        .orderBy('createdAt', descending: true);

    if (category != null && category.isNotEmpty) {
      query = query.where('category', isEqualTo: category);
    }

    if (brand != null && brand.isNotEmpty) {
      query = query.where('brand', isEqualTo: brand);
    }

    if (isActive != null) {
      query = query.where('isActive', isEqualTo: isActive);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return AmazonAffiliateModel.fromFirestore(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
    });
  } // This function is end

  // Validates Amazon ASIN format
  bool isValidASIN(String asin) {
    final asinRegex = RegExp(r'^[A-Z0-9]{10}$');
    return asinRegex.hasMatch(asin);
  } // This function is end

  // Validates Amazon affiliate URL
  bool isValidAffiliateUrl(String url) {
    return url.contains('amazon.in') &&
        url.contains('/dp/') &&
        url.contains('tag=');
  } // This function is end

  // Gets product statistics for admin dashboard
  Future<Map<String, int>> getProductStats() async {
    try {
      final snapshot = await _firestore
          .collection('amazon_affiliate_products')
          .get();

      int totalProducts = snapshot.docs.length;
      int activeProducts = 0;
      int featuredProducts = 0;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (data['isActive'] == true) activeProducts++;
        if (data['isFeatured'] == true) featuredProducts++;
      }

      return {
        'total': totalProducts,
        'active': activeProducts,
        'featured': featuredProducts,
        'inactive': totalProducts - activeProducts,
      };
    } catch (e) {
      log(' Error getting product stats: $e');
      return {'total': 0, 'active': 0, 'featured': 0, 'inactive': 0};
    }
  } // This function is end
} // This class is end
