import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:advisor_app/data/controllers/try_on_controller.dart';
import 'package:advisor_app/data/models/shop_item_model.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as path;

class ProductController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Add product to cart
  Future<String> addToCart(Shopmodel product) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return 'Please sign in to add to cart';

    try {
      final cartRef = _firestore
          .collection('carts')
          .doc(uid)
          .collection('items');
      await cartRef.add(product.toFirestore());
      return 'Added to cart';
    } catch (e) {
      return 'Failed to add to cart: $e';
    }
  }

  /// Upload user image to Firebase Storage and return download URL
  Future<String?> uploadImageToStorage(File imageFile) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        log('User not authenticated');
        return null;
      }

      // Generate unique filename
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${path.basename(imageFile.path)}';
      final storageRef = _storage.ref().child('user_images/$uid/$fileName');

      // Upload file
      log('Uploading image to Firebase Storage...');
      final uploadTask = storageRef.putFile(imageFile);

      // Wait for upload to complete
      final snapshot = await uploadTask;

      // Get download URL
      final downloadUrl = await snapshot.ref.getDownloadURL();
      log('Image uploaded successfully: $downloadUrl');

      return downloadUrl;
    } catch (e) {
      log('Error uploading image to Firebase Storage: $e');
      return null;
    }
  }

  /// Convert gs:// URL to download URL
  Future<String?> convertGsUrlToDownloadUrl(String gsUrl) async {
    try {
      if (!gsUrl.startsWith('gs://')) {
        // If it's already an HTTPS URL, return as is
        if (gsUrl.startsWith('https://')) {
          return gsUrl;
        }
        return null;
      }

      // Create reference from gs:// URL
      final ref = _storage.refFromURL(gsUrl);

      // Get download URL
      final downloadUrl = await ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      log('Error converting gs:// URL to download URL: $e');
      return null;
    }
  }

  // /// Fetch result from ModelsLab API
  // Future<TryOnResult?> fetchTryOnResult(
  //   String fetchUrl,
  //   String requestId,
  // ) async {
  //   try {
  //     final requestBody = {
  //       'key': 'cRyrZfiXmXCiFduQioZNE1QbRv1r6LXqtEkRjwKSlzY4AVqeODUEDfBLBJ7M',
  //     };

  //     log('Fetching result from: $fetchUrl');
  //     final response = await http
  //         .post(
  //           Uri.parse(fetchUrl),
  //           headers: {'Content-Type': 'application/json'},
  //           body: jsonEncode(requestBody),
  //         )
  //         .timeout(Duration(seconds: 20));

  //     log('Fetch response status: ${response.statusCode}');
  //     log('Fetch response body: ${response.body}');

  //     if (response.statusCode == 200) {
  //       final jsonResp = jsonDecode(response.body);
  //       return TryOnResult.fromMap(jsonResp);
  //     } else {
  //       log('Error fetching result: ${response.statusCode}');
  //       return null;
  //     }
  //   } catch (e) {
  //     log('Fetch API error: $e');
  //     return null;
  //   }
  // }

  // FIXED: Better response handling
  Future<TryOnResult?> fetchTryOnResult(
    String fetchUrl,
    String requestId,
  ) async {
    try {
      final requestBody = {
        'key': 'YIqovc8cCAK9aicqSX2Z7KZ7o5LiUTsfhpjnXdJM7BkJ13IEjL8yNzapN0Xs',
      };

      log('[log] Fetching result from: $fetchUrl');

      final response = await http
          .post(
            Uri.parse(fetchUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(requestBody),
          )
          .timeout(Duration(seconds: 20));

      log('[log] Fetch response status: ${response.statusCode}');
      log('[log] Fetch response body: ${response.body}');

      if (response.statusCode == 200) {
        final jsonResp = jsonDecode(response.body);

        // FIXED: Better validation for success response
        if (jsonResp['status'] == 'success') {
          final result = TryOnResult.fromMap(jsonResp);

          // Additional validation
          if (result.hasValidImage) {
            log('[log]  Valid try-on result found!');
            return result;
          } else {
            log('[log]  No valid image URL in successful response');
            // Try using proxy or future links
            if (result.proxyImages?.isNotEmpty == true) {
              log(
                '[log]  Attempting to use proxy URL: ${result.proxyImages!.first}',
              );
              return TryOnResult(
                generatedImageUrl: result.proxyImages!.first,
                status: 'success',
                message: 'Using proxy image',
                outputImages: result.outputImages,
                proxyImages: result.proxyImages,
                futureLinks: result.futureLinks,
                fetchResult: result.fetchResult,
                generationId: result.generationId,
                processingTime: result.processingTime,
                eta: result.eta,
              );
            } else if (result.futureLinks?.isNotEmpty == true) {
              log(
                '[log] 🔄 Attempting to use future URL: ${result.futureLinks!.first}',
              );
              return TryOnResult(
                generatedImageUrl: result.futureLinks!.first,
                status: 'success',
                message: 'Using future link',
                outputImages: result.outputImages,
                proxyImages: result.proxyImages,
                futureLinks: result.futureLinks,
                fetchResult: result.fetchResult,
                generationId: result.generationId,
                processingTime: result.processingTime,
                eta: result.eta,
              );
            }
          }
        }

        return TryOnResult.fromMap(jsonResp);
      } else {
        log('[log] Error fetching result: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      log('[log] Fetch API error: $e');
      return null;
    }
  }

  /// FINAL WORKING Try-On API - ALL Required Fields
  Future<TryOnResult?> generateTryOnImage(
    File userImage,
    String clothUrl,
    String clothType, {
    Function(String)? onStatusUpdate,
  }) async {
    try {
      log('Starting fashion try-on generation...');
      onStatusUpdate?.call('Starting AI generation...');

      // Upload user image to Firebase Storage
      String? userImageUrl = await uploadImageToStorage(userImage);

      if (userImageUrl == null) {
        log('Failed to upload user image');
        onStatusUpdate?.call(' Failed to upload image');
        return null;
      }

      log('User image uploaded: $userImageUrl');

      // Convert cloth URL if it's a gs:// URL
      String? clothDownloadUrl = clothUrl;
      if (clothUrl.startsWith('gs://')) {
        clothDownloadUrl = await convertGsUrlToDownloadUrl(clothUrl);
        if (clothDownloadUrl == null) {
          log('Failed to convert cloth URL');
          onStatusUpdate?.call(' Failed to process cloth image');
          return null;
        }
      }

      log('Cloth URL: $clothDownloadUrl');
      onStatusUpdate?.call('⚡ Sending to AI server...');

      // COMPLETE REQUIRED FIELDS - NO OPTIONAL PARAMETERS
      final requestBody = {
        'key': 'YIqovc8cCAK9aicqSX2Z7KZ7o5LiUTsfhpjnXdJM7BkJ13IEjL8yNzapN0Xs',
        // REQUIRED: Simple prompt
        'prompt': 'person wearing cloth',
        // REQUIRED: Images
        'init_image': userImageUrl,
        'cloth_image': clothDownloadUrl,
        'cloth_type': clothType,
        // NO OTHER PARAMETERS - Let API use all defaults
      };

      log('Sending WORKING request to ModelsLab Fashion API...');
      log('Request body: ${jsonEncode(requestBody)}');

      final response = await http
          .post(
            Uri.parse('https://modelslab.com/api/v6/image_editing/fashion'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(requestBody),
          )
          .timeout(Duration(seconds: 60));

      log('Response status: ${response.statusCode}');
      log('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final jsonResp = jsonDecode(response.body);

        // Check if it's processing
        if (jsonResp['status'] == 'processing') {
          final fetchUrl = jsonResp['fetch_result'];
          final requestId = jsonResp['id'].toString();
          final eta = jsonResp['eta'] ?? 10;

          onStatusUpdate?.call('🔄 Processing... ETA: ${eta}s');

          // Patient polling for presentation
          return await _pollForResult(fetchUrl, requestId, eta, onStatusUpdate);
        } else if (jsonResp['status'] == 'success') {
          onStatusUpdate?.call('✅ Generation completed!');
          return TryOnResult.fromMap(jsonResp);
        } else if (jsonResp['status'] == 'error') {
          final errorMsg = jsonResp['message'] ?? 'Unknown error';
          onStatusUpdate?.call('❌ Error: $errorMsg');
          return TryOnResult.fromMap(jsonResp);
        }
      } else {
        log('Error generating fashion try-on: ${response.statusCode}');
        log('Error body: ${response.body}');
        onStatusUpdate?.call('❌ Server error occurred');
        return null;
      }
    } catch (e) {
      log('Fashion try-on API error: $e');
      onStatusUpdate?.call('❌ Network error occurred');
      return null;
    }

    return null;
  }

  /// Patient polling for presentation success
  Future<TryOnResult?> _pollForResult(
    String fetchUrl,
    String requestId,
    int initialEta,
    Function(String)? onStatusUpdate,
  ) async {
    int attempts = 0;
    const maxAttempts = 120; // 20 minutes maximum wait
    const delay = 10; // Fixed 10-second intervals

    while (attempts < maxAttempts) {
      await Future.delayed(Duration(seconds: delay));
      attempts++;

      // Professional presentation messages
      if (attempts <= 30) {
        onStatusUpdate?.call(
          '🎨 AI is creating your try-on... ($attempts/120)',
        );
      } else if (attempts <= 70) {
        onStatusUpdate?.call('⚡ Processing in progress... ($attempts/120)');
      } else if (attempts <= 100) {
        onStatusUpdate?.call('🔄 Almost ready... ($attempts/120)');
      } else {
        onStatusUpdate?.call('⏰ Final processing... ($attempts/120)');
      }

      final result = await fetchTryOnResult(fetchUrl, requestId);

      if (result != null) {
        if (result.status == 'success' && result.hasValidImage) {
          onStatusUpdate?.call('🎉 Your AI try-on is ready!');
          return result;
        } else if (result.status == 'processing') {
          // Continue patiently
          onStatusUpdate?.call('🎨 Still working on your perfect look...');
          continue;
        } else if (result.status == 'error') {
          onStatusUpdate?.call('❌ Generation failed: ${result.message}');
          return result;
        }
      }
    }

    onStatusUpdate?.call(
      '⏱️ Generation taking longer than expected. Result may be ready soon.',
    );
    return null;
  }

  /// Get download URL for display in UI
  Future<String?> getDisplayUrl(String url) async {
    if (url.startsWith('gs://')) {
      return await convertGsUrlToDownloadUrl(url);
    }
    return url;
  }
}
