// lib/controller/shop_controller.dart - Enhanced
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:advisor_app/data/models/owner_details_model.dart';

class ShopController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;

  // Follow/Unfollow Shop
  Future<bool> toggleFollowShop(String shopId) async {
    try {
      if (currentUserId == null) return false;

      return await _firestore.runTransaction((transaction) async {
        final shopDoc = _firestore.collection('shops').doc(shopId);
        final userDoc = _firestore.collection('users').doc(currentUserId);

        final shopSnapshot = await transaction.get(shopDoc);
        final userSnapshot = await transaction.get(userDoc);

        if (!shopSnapshot.exists) throw Exception('Shop not found');

        final shopData = shopSnapshot.data()!;
        List<String> followers = List<String>.from(shopData['followers'] ?? []);
        int followersCount = shopData['followersCount'] ?? 0;

        List<String> following = [];
        if (userSnapshot.exists) {
          following = List<String>.from(
            userSnapshot.data()?['following'] ?? [],
          );
        }

        bool isFollowing = followers.contains(currentUserId);

        if (isFollowing) {
          followers.remove(currentUserId);
          following.remove(shopId);
          followersCount = (followersCount - 1)
              .clamp(0, double.infinity)
              .toInt();
        } else {
          followers.add(currentUserId!);
          if (!following.contains(shopId)) {
            following.add(shopId);
          }
          followersCount++;
        }

        transaction.update(shopDoc, {
          'followers': followers,
          'followersCount': followersCount,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.set(userDoc, {
          'following': following,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        return !isFollowing;
      });
    } catch (e) {
      debugPrint('Error toggling follow: $e');
      return false;
    }
  }

  // Check Follow Status
  Future<bool> isFollowingShop(String shopId) async {
    try {
      if (currentUserId == null) return false;

      final shopDoc = await _firestore.collection('shops').doc(shopId).get();
      if (!shopDoc.exists) return false;

      List<String> followers = List<String>.from(
        shopDoc.data()?['followers'] ?? [],
      );
      return followers.contains(currentUserId);
    } catch (e) {
      debugPrint('Error checking follow status: $e');
      return false;
    }
  }

  // Get Followers Count Stream
  Stream<int> getFollowersCount(String shopId) {
    return _firestore.collection('shops').doc(shopId).snapshots().map((doc) {
      if (!doc.exists) return 0;
      return doc.data()?['followersCount'] ?? 0;
    });
  }

  // Get Owner Details
  Future<OwnerDetails?> getOwnerDetails(
    String shopId,
    String shopName,
    String shopAddress,
  ) async {
    try {
      final shopDoc = await _firestore.collection('shops').doc(shopId).get();

      if (shopDoc.exists) {
        return OwnerDetails.fromMap(shopDoc.data()!, shopName, shopAddress);
      }
      return null;
    } catch (e) {
      debugPrint('Error getting owner details: $e');
      return null;
    }
  }

  // Contact Methods
  Future<void> makePhoneCall(String phoneNumber) async {
    try {
      final Uri phoneUri = Uri(scheme: 'tel', path: phoneNumber);
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
      } else {
        throw 'Could not launch phone dialer';
      }
    } catch (e) {
      debugPrint('Error making phone call: $e');
      rethrow;
    }
  }

  Future<void> sendEmail(String email) async {
    try {
      final Uri emailUri = Uri(
        scheme: 'mailto',
        path: email,
        query:
            'subject=Inquiry about your shop&body=Hello, I found your shop on the app.',
      );
      if (await canLaunchUrl(emailUri)) {
        await launchUrl(emailUri);
      } else {
        throw 'Could not launch email app';
      }
    } catch (e) {
      debugPrint('Error sending email: $e');
      rethrow;
    }
  }

  Future<void> sendWhatsAppMessage(String phoneNumber) async {
    try {
      final Uri whatsappUri = Uri.parse(
        'https://wa.me/$phoneNumber?text=Hello, I found your shop on the app and I\'m interested in your products.',
      );

      if (await canLaunchUrl(whatsappUri)) {
        await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
      } else {
        throw 'WhatsApp not available';
      }
    } catch (e) {
      debugPrint('Error sending WhatsApp message: $e');
      rethrow;
    }
  }

  // Utility Methods
  String formatFollowersCount(int count) {
    if (count < 1000) {
      return count.toString();
    } else if (count < 1000000) {
      double value = count / 1000.0;
      return '${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1)}K';
    } else {
      double value = count / 1000000.0;
      return '${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1)}M';
    }
  }
}
