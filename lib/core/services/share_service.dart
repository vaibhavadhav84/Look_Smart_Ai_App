import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:advisor_app/data/models/shop_item_model.dart';

class ShareController {
  // Global key for tracking loading dialog
  // static GlobalKey<NavigatorState>? _loadingDialogKey;

  // Safe substring helper method
  static String _safeSubstring(String text, int maxLength) {
    if (text.isEmpty) return 'A must-have fashion item!';
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }

  // Safe Navigator pop
  static void _safePopDialog(BuildContext context) {
    try {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint('Error popping dialog: $e');
    }
  }

  // Share product with text only
  static Future<void> shareProduct(
    Shopmodel product,
    BuildContext context,
  ) async {
    try {
      HapticFeedback.lightImpact();

      final String description = _safeSubstring(
        product.itemDescription.isNotEmpty
            ? product.itemDescription
            : 'A must-have fashion item!',
        150,
      );

      final String shareText =
          '''
🛍️ Check out this amazing product!

${product.itemBrand}
Price: ₹${product.itemPrice}
Category: ${product.itemType}

$description

Download our Fashion Store app to explore more products!
#Fashion #Shopping #Style
''';

      // ignore: deprecated_member_use
      await Share.share(
        shareText,
        subject: '${product.itemBrand} - Fashion Store',
      );

      await _trackShareEvent(product, 'text_share');
    } catch (e) {
      debugPrint('Error sharing product: $e');
      // ignore: use_build_context_synchronously
      _showErrorSnackBar(context, 'Failed to share product');
    }
  }

  // Share product with image - FIXED
  static Future<void> shareProductWithImage(
    Shopmodel product,
    BuildContext context,
  ) async {
    // Track loading dialog context
    BuildContext? loadingContext;

    try {
      HapticFeedback.lightImpact();

      if (product.itemImagePath.isNotEmpty) {
        // Show loading - Store context
        loadingContext = await _showLoadingDialog(context);

        // Download image from URL
        final XFile? imageFile = await _downloadImage(product.itemImagePath);

        // Close loading dialog safely
        if (!context.mounted) return;
        if (loadingContext != null) {
          _safePopDialog(loadingContext);
        }

        if (imageFile != null) {
          final String description = _safeSubstring(
            product.itemDescription.isNotEmpty
                ? product.itemDescription
                : 'A must-have fashion item!',
            100,
          );

          final String shareText =
              '''
🛍️ ${product.itemBrand}

💰 Price: ₹${product.itemPrice}
📦 Category: ${product.itemType}

$description

Download our Fashion Store app! 🛒
#Fashion #Shopping #Style
''';
          if (!context.mounted) return;

          // ignore: deprecated_member_use
          await Share.shareXFiles(
            [imageFile],
            text: shareText,
            subject: '${product.itemBrand} - Fashion Store',
          );

          await _trackShareEvent(product, 'image_share');
        } else {
          // Fallback to text share
          await shareProduct(product, context);
        }
      } else {
        // No image, share text only
        await shareProduct(product, context);
      }
    } catch (e) {
      // Close loading dialog if still open
      if (!context.mounted) return;

      if (loadingContext != null) {
        _safePopDialog(loadingContext);
      }

      debugPrint('Error sharing product with image: $e');
      _showErrorSnackBar(context, 'Failed to share product');
    }
  }

  // Share via WhatsApp - FIXED
  static Future<void> shareViaWhatsApp(
    Shopmodel product,
    BuildContext context,
  ) async {
    try {
      final String description = _safeSubstring(
        product.itemDescription.isNotEmpty
            ? product.itemDescription
            : 'Check out this amazing product!',
        80,
      );

      final String message =
          '''
🛍️ ${product.itemBrand}
💰 ₹${product.itemPrice}
📦 ${product.itemType}

$description

Download Fashion Store app!
''';

      // ignore: deprecated_member_use
      await Share.share(message);
      await _trackShareEvent(product, 'whatsapp_share');
    } catch (e) {
      if (!context.mounted) return;

      debugPrint('Error sharing via WhatsApp: $e');
      _showErrorSnackBar(context, 'Failed to share via WhatsApp');
    }
  }

  // Download image from URL
  static Future<XFile?> _downloadImage(String imageUrl) async {
    try {
      final response = await http
          .get(
            Uri.parse(imageUrl),
            headers: {'User-Agent': 'FashionStoreApp/1.0'},
          )
          .timeout(const Duration(seconds: 30)); // Add timeout

      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;
        final tempDir = await getTemporaryDirectory();
        final fileName = 'product_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final file = File('${tempDir.path}/$fileName');

        await file.writeAsBytes(bytes);
        return XFile(file.path);
      }
    } catch (e) {
      debugPrint('Error downloading image: $e');
    }
    return null;
  }

  // Create shareable link
  static Future<String> createShareableLink(Shopmodel product) async {
    final String baseUrl = 'https://fashionstore.app';
    final String productLink =
        '$baseUrl/product/${product.id ?? 'unknown'}?ref=share';

    await _trackShareEvent(product, 'link_created');

    return productLink;
  }

  // Track share analytics - Safe implementation
  static Future<void> _trackShareEvent(
    Shopmodel product,
    String shareType,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('analytics')
          .doc('shares')
          .collection('events')
          .add({
            'productId': product.id ?? 'unknown',
            'productName': product.itemBrand,
            'shareType': shareType,
            'timestamp': FieldValue.serverTimestamp(),
            'platform': Platform.isAndroid ? 'android' : 'ios',
          })
          .timeout(const Duration(seconds: 10)); // Add timeout
    } catch (e) {
      debugPrint('Error tracking share event: $e');
      // Don't throw, just log
    }
  }

  // Show loading dialog - Returns context
  static Future<BuildContext?> _showLoadingDialog(BuildContext context) async {
    try {
      BuildContext? dialogContext;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext ctx) {
          dialogContext = ctx;
          // ignore: deprecated_member_use
          return WillPopScope(
            onWillPop: () async => false,
            child: AlertDialog(
              backgroundColor: Colors.black.withValues(alpha: 0.8),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    color: Colors.orange,
                    strokeWidth: 3,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Preparing to share...',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
          );
        },
      );

      return dialogContext;
    } catch (e) {
      debugPrint('Error showing loading dialog: $e');
      return null;
    }
  }

  // Show error snackbar - Safe implementation
  static void _showErrorSnackBar(BuildContext context, String message) {
    try {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error showing snack bar: $e');
    }
  }
}
