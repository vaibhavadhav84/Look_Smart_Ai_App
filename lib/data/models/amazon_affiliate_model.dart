import 'package:cloud_firestore/cloud_firestore.dart';

// Model for storing Amazon affiliate product details
class AmazonAffiliateModel {
  final String? id;
  final String productName;
  final String productDescription;
  final String category; // shirts, t-shirts, hoodies, sweatshirts, jeans
  final String brand;
  final String amazonASIN; // Amazon product ID
  final String affiliateUrl; // Your affiliate link
  final String originalPrice;
  final String salePrice;
  final String imageUrl;
  final String amazonRating;
  final String size; // S, M, L, XL, XXL
  final String color;
  final String gender; // Men, Women, Unisex
  final bool isActive;
  final bool isFeatured;
  final String addedBy; // Admin user ID
  final DateTime createdAt;
  final DateTime updatedAt;

  AmazonAffiliateModel({
    this.id,
    required this.productName,
    required this.productDescription,
    required this.category,
    required this.brand,
    required this.amazonASIN,
    required this.affiliateUrl,
    required this.originalPrice,
    required this.salePrice,
    required this.imageUrl,
    required this.amazonRating,
    required this.size,
    required this.color,
    required this.gender,
    this.isActive = true,
    this.isFeatured = false,
    required this.addedBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  // Converts model to Firebase document format
  Map<String, dynamic> toFirestore() {
    return {
      'productName': productName,
      'productDescription': productDescription,
      'category': category,
      'brand': brand,
      'amazonASIN': amazonASIN,
      'affiliateUrl': affiliateUrl,
      'originalPrice': originalPrice,
      'salePrice': salePrice,
      'imageUrl': imageUrl,
      'amazonRating': amazonRating,
      'size': size,
      'color': color,
      'gender': gender,
      'isActive': isActive,
      'isFeatured': isFeatured,
      'addedBy': addedBy,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  } // This function is end

  // Creates model from Firebase document
  factory AmazonAffiliateModel.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    return AmazonAffiliateModel(
      id: id,
      productName: data['productName'] ?? '',
      productDescription: data['productDescription'] ?? '',
      category: data['category'] ?? '',
      brand: data['brand'] ?? '',
      amazonASIN: data['amazonASIN'] ?? '',
      affiliateUrl: data['affiliateUrl'] ?? '',
      originalPrice: data['originalPrice'] ?? '',
      salePrice: data['salePrice'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      amazonRating: data['amazonRating'] ?? '0.0',
      size: data['size'] ?? '',
      color: data['color'] ?? '',
      gender: data['gender'] ?? '',
      isActive: data['isActive'] ?? true,
      isFeatured: data['isFeatured'] ?? false,
      addedBy: data['addedBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  } // This function is end
} // This class is end
