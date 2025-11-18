// lib/model/shop_model_enhanced.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Shop {
  String? id;
  String name;
  String image;
  String city;
  double latitude;
  double longitude;
  String time;
  int followersCount;
  String ownerId;
  String ownerPhone;
  String ownerEmail;
  List<String> followers; // List of user IDs who follow this shop
  DateTime createdAt;
  DateTime updatedAt;

  Shop({
    this.id,
    required this.name,
    required this.image,
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.time,
    this.followersCount = 0,
    required this.ownerId,
    this.ownerPhone = '',
    this.ownerEmail = '',
    this.followers = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  factory Shop.fromFirestore(Map<String, dynamic> data, String id) {
    return Shop(
      id: id,
      name: data['name'] ?? '',
      image: data['image'] ?? '',
      city: data['city'] ?? '',
      latitude: (data['latitude'] ?? 0.0).toDouble(),
      longitude: (data['longitude'] ?? 0.0).toDouble(),
      time: data['time'] ?? 'Closed',
      followersCount: data['followersCount'] ?? 0,
      ownerId: data['ownerId'] ?? '',
      ownerPhone: data['ownerPhone'] ?? '',
      ownerEmail: data['ownerEmail'] ?? '',
      followers: List<String>.from(data['followers'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'image': image,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
      'time': time,
      'followersCount': followersCount,
      'ownerId': ownerId,
      'ownerPhone': ownerPhone,
      'ownerEmail': ownerEmail,
      'followers': followers,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}
