import 'dart:developer';
import 'dart:io';
import 'package:advisor_app/core/services/share_service.dart';
import 'package:advisor_app/data/controllers/product_controller.dart';
import 'package:advisor_app/data/models/cart_item_model.dart';

import 'package:advisor_app/features/customer/cart/cart_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:advisor_app/data/models/shop_item_model.dart';
import 'package:advisor_app/features/customer/checkout/checkout_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// This is the main product details screen that shows complete product information
// It includes AI-powered virtual try-on feature, shopping cart, and checkout functionality
// Users can take photos, try on clothes virtually, select sizes/colors, and purchase items
class ProductDetailsScreen extends StatefulWidget {
  final Shopmodel product; // Product data passed from previous screen
  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

// State class that manages all the product screen functionality and user interactions
// Handles virtual try-on AI, Firebase storage, user preferences, and shopping features
class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  // Basic product selection variables that user can change
  String selectedSize = 'L'; // Currently selected product size (S, M, L, XL)
  int quantity = 1; // Number of items user wants to buy
  bool isFavorite = false; // Whether user has marked this as favorite
  int selectedColorIndex = 1; // Index of selected color variant (0-3)

  // Firebase instances for user authentication and data storage
  final FirebaseAuth auth = FirebaseAuth.instance; // Handles user login/logout
  final FirebaseFirestore firestore =
      FirebaseFirestore.instance; // Stores user data

  // AI virtual try-on related variables and controllers
  final ProductController controller =
      ProductController(); // Manages AI try-on API calls
  final ImagePicker picker =
      ImagePicker(); // Handles camera/gallery image selection
  XFile? userImage; // User's photo for virtual try-on
  String? generatedImageUrl; // AI-generated try-on result image URL
  String? productDisplayUrl; // Converted product image URL for display
  bool isLoading = false; // Shows loading spinner during AI processing
  bool isLoadingProductImage =
      true; // Shows loading while fetching product image
  String? errorMessage; // Displays error messages to user
  String? statusMessage; // Shows current AI processing status
  String selectedClothType = 'upper_body'; // Type of clothing for AI processing
  bool showTryOnResult = false; // Controls visibility of try-on result section

  // Runs automatically when screen loads - sets up initial data and loads preferences
  // This ensures user sees their saved preferences (size, favorites) when opening product
  @override
  void initState() {
    super.initState();
    loadProductImage(); // Load and convert product image for display
    loadUserPreferences(); // Get user's saved preferences from Firebase
  }

  // Loads user's saved preferences from Firebase database
  // Gets user's default size, favorite products list, and other saved settings
  // This personalizes the experience by remembering user choices across app sessions
  Future<void> loadUserPreferences() async {
    try {
      final uid = auth.currentUser?.uid; // Get current logged-in user ID
      if (uid == null) return; // Exit if user not logged in

      // Fetch user preferences document from Firebase
      final userPrefsDoc = await firestore
          .collection('userPreferences')
          .doc(uid)
          .get();

      // Update UI with saved preferences if they exist
      if (userPrefsDoc.exists) {
        final data = userPrefsDoc.data() ?? {};
        setState(() {
          selectedSize =
              data['defaultSize'] ?? 'L'; // Use saved size or default to L
          isFavorite =
              (data['favoriteProducts'] as List?)?.contains(
                widget.product.id,
              ) ??
              false; // Check if this product is in favorites
        });
      }
    } catch (e) {
      log('Error loading user preferences: $e');
    }
  }

  // Saves user's current selection (size, color, quantity) to Firebase for analytics
  // This helps track user behavior and provides data for improving the app
  // Also updates user preferences for better personalization in future sessions
  Future<void> saveUserSelection(String selectionType, dynamic value) async {
    try {
      final uid = auth.currentUser?.uid;
      if (uid == null) return;

      // Create selection data record for analytics
      final selectionData = {
        'userId': uid,
        'productId': widget.product.id,
        'selectionType': selectionType, // 'size', 'color', 'quantity'
        'value': value, // Selected value
        'timestamp': FieldValue.serverTimestamp(),
      };

      // Save selection to analytics collection
      await firestore.collection('userSelections').add(selectionData);

      // Update user preferences with latest choices
      await firestore.collection('userPreferences').doc(uid).set({
        'lastSize': selectionType == 'size' ? value : selectedSize,
        'lastColorIndex': selectionType == 'color' ? value : selectedColorIndex,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      log('Error saving user selection: $e');
    }
  }

  // Records user interactions with the product for analytics and business insights
  // Tracks actions like adding to cart, trying on, buying, sharing, etc.
  // This data helps understand user behavior and improve the shopping experience
  Future<void> saveProductInteraction(
    String interactionType, [
    Map<String, dynamic>? additionalData,
  ]) async {
    try {
      final uid = auth.currentUser?.uid;
      if (uid == null) return;

      // Create interaction record with user and product details
      final interactionData = {
        'userId': uid,
        'productId': widget.product.id,
        'productName': widget.product.itemBrand,
        'interactionType':
            interactionType, // 'addedtocart', 'tryon', 'favorite', etc.
        'selectedSize': selectedSize,
        // 'selectedColor': getColorNameByIndex(selectedColorIndex),
        'quantity': quantity,
        'timestamp': FieldValue.serverTimestamp(),
        ...?additionalData, // Include any additional interaction data
      };

      await firestore.collection('productInteractions').add(interactionData);
    } catch (e) {
      log('Error saving product interaction: $e');
    }
  }

  // Toggles favorite status for the product and saves to user preferences
  // Provides visual feedback with haptic vibration and success/error messages
  // Updates Firebase immediately so favorites are synced across user's devices
  Future<void> toggleFavorite() async {
    try {
      final uid = auth.currentUser?.uid;
      if (uid == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to add favorites')),
        );
        return;
      }

      // Update UI immediately for better user experience
      setState(() {
        isFavorite = !isFavorite;
      });

      HapticFeedback.lightImpact(); // Provide haptic feedback

      // Update favorites list in Firebase
      await firestore.collection('userPreferences').doc(uid).set({
        'favoriteProducts': isFavorite
            ? FieldValue.arrayUnion([widget.product.id]) // Add to favorites
            : FieldValue.arrayRemove([
                widget.product.id,
              ]), // Remove from favorites
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Track this interaction for analytics
      await saveProductInteraction(
        isFavorite ? 'favorite_added' : 'favorite_removed',
      );

      // Show confirmation message to user
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isFavorite ? 'Added to favorites!' : 'Removed from favorites!',
          ),
          backgroundColor: isFavorite ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      // Revert UI change if Firebase update failed
      setState(() {
        isFavorite = !isFavorite;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error updating favorites: $e')));
    }
  }

  // Loads and converts product image from Firebase storage for display
  // Converts Firebase storage path to downloadable URL that can be shown in UI
  // Updates loading state to show/hide loading spinner appropriately
  Future<void> loadProductImage() async {
    if (widget.product.itemImagePath.isNotEmpty) {
      final displayUrl = await controller.getDisplayUrl(
        widget.product.itemImagePath,
      );
      setState(() {
        productDisplayUrl = displayUrl;
        isLoadingProductImage = false; // Stop showing loading spinner
      });
    } else {
      setState(() {
        isLoadingProductImage = false; // No image to load
      });
    }
  }

  // Shows dialog with camera and gallery options for virtual try-on feature
  // Allows user to take new photo or select existing photo for AI processing
  // Tracks when user starts the virtual try-on process for analytics
  void showImageSelectionDialog() {
    saveProductInteraction('try_on_initiated'); // Track try-on start

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.white.withValues(alpha: 0.95), Colors.white],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Select Your Photo',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 20),

              // Camera option - take new photo
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.camera_alt, color: Colors.blue),
                ),
                title: const Text('Camera'),
                subtitle: const Text('Take a new photo'),
                onTap: () {
                  Navigator.pop(context);
                  pickUserImage(ImageSource.camera);
                },
              ),

              const SizedBox(height: 10),

              // Gallery option - select existing photo
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.photo_library, color: Colors.green),
                ),
                title: const Text('Gallery'),
                subtitle: const Text('Choose from gallery'),
                onTap: () {
                  Navigator.pop(context);
                  pickUserImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Handles image selection from camera or gallery for virtual try-on
  // Compresses and resizes image for faster AI processing and reduced bandwidth
  // Resets previous try-on results when new image is selected
  Future<void> pickUserImage(ImageSource source) async {
    try {
      final XFile? pickedImage = await picker.pickImage(
        source: source,
        maxWidth: 1024, // Limit width for faster processing
        maxHeight: 1024, // Limit height for faster processing
        imageQuality: 85, // Compress image to reduce file size
      );

      if (pickedImage != null) {
        setState(() {
          userImage = pickedImage;
          generatedImageUrl = null; // Clear previous try-on result
          errorMessage = null; // Clear any previous errors
          statusMessage = null; // Clear status messages
          showTryOnResult = false; // Hide previous try-on result
        });

        // Track image selection for analytics
        await saveProductInteraction('photo_selected', {
          'imageSource': source == ImageSource.camera ? 'camera' : 'gallery',
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = "Error picking image: $e";
      });
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
    }
  }

  // Processes user image with AI to generate virtual try-on result
  // Calls external AI API to blend user photo with product image
  // Shows real-time status updates and handles success/error cases appropriately
  Future<void> onTryOnPressed() async {
    if (userImage == null) return; // Exit if no user image selected

    setState(() {
      isLoading = true; // Show loading spinner
      errorMessage = null; // Clear previous errors
      statusMessage = 'Starting generation...'; // Show initial status
      generatedImageUrl = null; // Clear previous result
    });

    // Track try-on start for analytics
    await saveProductInteraction('try_on_started', {
      'selectedSize': selectedSize,
      // 'selectedColor': getColorNameByIndex(selectedColorIndex),
    });

    try {
      // Call AI API to generate virtual try-on image
      final result = await controller.generateTryOnImage(
        File(userImage!.path), // User's photo file
        widget.product.itemImagePath, // Product image path
        selectedClothType, // Type of clothing (upper_body, etc.)
        onStatusUpdate: (status) {
          // Update UI with real-time AI processing status
          if (mounted) {
            setState(() {
              statusMessage = status;
            });
          }
        },
      );

      // Update UI with try-on result
      setState(() {
        if (result != null && result.hasValidImage) {
          generatedImageUrl = result.generatedImageUrl; // Show result image
          statusMessage = 'Generation completed successfully!';
          errorMessage = null;
          showTryOnResult = true; // Show result section
        } else {
          errorMessage = result?.message ?? 'Failed to generate try-on image.';
          statusMessage = null;
        }
        isLoading = false; // Hide loading spinner
      });

      // Track try-on result for analytics
      await saveProductInteraction(
        result != null && result.hasValidImage
            ? 'try_on_success'
            : 'try_on_failed',
        {'resultUrl': generatedImageUrl, 'errorMessage': errorMessage},
      );

      // Auto-hide success message after 3 seconds
      if (result != null && result.hasValidImage) {
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() {
              statusMessage = null;
            });
          }
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Error: $e';
        statusMessage = null;
        isLoading = false;
      });

      await saveProductInteraction('try_on_error', {'error': e.toString()});
    }
  }

  // Converts color index number to readable color name for display and analytics
  // Used in UI labels and data tracking to show human-readable color names
  // Maps numeric indices (0-3) to actual color names like 'Grey', 'Orange', etc.

  // Main build method that creates the complete product details screen UI
  // Uses gradient background matching app theme and organizes content in scrollable layout
  // Includes all sections: images, try-on results, product details, and action buttons
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff0F2027), // App's dark theme background
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xff0F2027),
              Color(0xff203A43),
              Color(0xff2C5364),
            ], // App's signature gradient background
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              buildAppBar(), // Top navigation with back button and share
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      buildProductImageSection(),

                      if (userImage != null) buildUserImageSection(),

                      if (showTryOnResult && generatedImageUrl != null)
                        buildTryOnResultSection(),

                      Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            buildProductTitle(), // Product name and price
                            const SizedBox(height: 20),
                            buildSizeSelection(), // Size picker (S, M, L, XL)
                            const SizedBox(height: 20),
                            buildQuantitySelector(), // Quantity increase/decrease
                            const SizedBox(height: 20),
                            buildDescription(), // Product description with expand/collapse
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              buildBottomButtons(), // Add to Cart and Buy Now buttons
            ],
          ),
        ),
      ),
    );
  }

  // Builds section showing user's selected image with try-on button and status
  // Displays user photo in styled container with orange border to indicate selection
  // Includes try-on processing button and real-time status messages during AI processing
  Widget buildUserImageSection() {
    return Container(
      height: 400,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Stack(
        children: [
          // User's selected photo display container
          Container(
            width: double.infinity,
            height: 350,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.orange.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.file(File(userImage!.path), fit: BoxFit.fill),
            ),
          ),

          // "Your Photo" label badge
          Positioned(
            top: 15,
            left: 15,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.orange, Colors.orange.shade700],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Your Photo',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ),

          // Try-On processing button with loading states
          Positioned(
            bottom: 0,
            right: 20,
            child: GestureDetector(
              onTap: isLoading ? null : onTryOnPressed,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isLoading
                        ? [Colors.grey, Colors.grey.shade600] // Disabled state
                        : [Colors.green, Colors.green.shade700], // Active state
                  ),
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: (isLoading ? Colors.grey : Colors.green)
                          .withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isLoading)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    else
                      const Icon(
                        Icons.auto_fix_high,
                        color: Colors.white,
                        size: 20,
                      ),
                    const SizedBox(width: 6),
                    Text(
                      isLoading ? 'Processing...' : 'Try On',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Real-time AI processing status message
          if (statusMessage != null)
            Positioned(
              bottom: 15,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  statusMessage!,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Builds section displaying AI-generated virtual try-on result
  // Shows the generated image with save and share action buttons
  // Includes close button to hide result and return to normal view
  Widget buildTryOnResultSection() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with title and close button
          Row(
            children: [
              const Icon(Icons.auto_fix_high, color: Colors.green, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Virtual Try-On Result',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => showTryOnResult = false),
                child: Icon(
                  Icons.close,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // AI-generated try-on result image
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Image.network(
              generatedImageUrl!,
              height: 300,
              width: double.infinity,
              fit: BoxFit.fill,
              errorBuilder: (_, _, _) => Container(
                height: 300,
                color: Colors.grey[300],
                child: const Center(child: Icon(Icons.broken_image, size: 48)),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Action buttons for save and share
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.download, size: 20),
                  label: const Text('Save'),
                  onPressed: () {
                    saveProductInteraction('try_on_result_saved');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Save functionality coming soon!'),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.share, size: 20),
                  label: const Text('Share'),
                  onPressed: () {
                    saveProductInteraction('try_on_result_shared');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Share functionality coming soon!'),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Builds top navigation bar with back button, title, and share button
  // Uses semi-transparent containers matching the app's design theme
  // Share button opens bottom sheet with multiple sharing options
  Widget buildAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back navigation button
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              child: const Icon(
                Icons.arrow_back,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          // Screen title
          const Text(
            'Details',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          // Share button
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: GestureDetector(
              onTap: () => _showShareOptions(context),
              child: const Icon(Icons.share, color: Colors.white, size: 24),
            ),
          ),
        ],
      ),
    );
  }

  // Builds main product image section with favorite button, try-on button, and color variants
  // Shows product image with loading state, favorite heart icon, and try-on entry point
  // Color variant selector at bottom allows users to see different product colors
  Widget buildProductImageSection() {
    return SizedBox(
      height: 450,
      child: Stack(
        children: [
          // Main product image container
          Container(
            width: double.infinity,
            height: 450,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.white, Color(0xFFF8F9FA)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: isLoadingProductImage
                  ? const Center(child: CircularProgressIndicator())
                  : (productDisplayUrl != null && productDisplayUrl!.isNotEmpty)
                  ? Image.network(
                      productDisplayUrl!,
                      fit: BoxFit.fill,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(Icons.image, size: 50, color: Colors.grey),
                      ),
                    )
                  : const Center(
                      child: Icon(Icons.image, size: 50, color: Colors.grey),
                    ),
            ),
          ),

          // Favorite button with heart icon
          Positioned(
            top: 20,
            right: 40,
            child: GestureDetector(
              onTap: toggleFavorite,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? Colors.red : Colors.grey,
                  size: 24,
                ),
              ),
            ),
          ),

          // "Try Shirt" button to start virtual try-on process
          Positioned(
            bottom: 20,
            right: 40,
            child: GestureDetector(
              onTap: showImageSelectionDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.orange, Colors.orange.shade700],
                  ),
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.orange.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.checkroom, color: Colors.white, size: 20),
                    SizedBox(width: 6),
                    Text(
                      'Try Shirt',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _showFullTitle = false;

  Widget buildProductTitle() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  widget.product.itemBrand.isNotEmpty
                      ? widget.product.itemBrand
                      : 'Cotton T- Shirt', // Fallback product name
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  maxLines: _showFullTitle
                      ? null
                      : 2, // Limit lines when collapsed
                  overflow: _showFullTitle ? null : TextOverflow.ellipsis,
                ),
              ),
              Text(
                widget.product.itemPrice.isNotEmpty
                    ? '₹${widget.product.itemPrice}' // Indian rupee symbol
                    : '',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Outerwear Men', // Product category
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _showFullTitle = !_showFullTitle),
                child: Text(
                  _showFullTitle ? 'Show Less' : 'Learn More',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.orange,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Builds size selection section with standard clothing sizes (S, M, L, XL)
  // Shows selectable size options with visual feedback and gradient styling
  // Saves selected size to user preferences and provides haptic feedback
  Widget buildSizeSelection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Size',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: ['S', 'M', 'L', 'XL'].map((size) {
              bool isSelected = selectedSize == size;
              return GestureDetector(
                onTap: () {
                  setState(() => selectedSize = size);
                  HapticFeedback.selectionClick(); // Haptic feedback
                  saveUserSelection('size', size); // Save size selection
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 15),
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? LinearGradient(
                            colors: [Colors.orange, Colors.orange.shade700],
                          )
                        : LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.1),
                              Colors.white.withValues(alpha: 0.05),
                            ],
                          ),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: isSelected
                          ? Colors.orange
                          : Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      size,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // Builds quantity selector with increase/decrease buttons
  // Allows users to select how many items they want to purchase
  // Prevents quantity from going below 1 and provides haptic feedback
  Widget buildQuantitySelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Quantity',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          Row(
            children: [
              // Decrease quantity button
              GestureDetector(
                onTap: () {
                  if (quantity > 1) {
                    setState(() => quantity--);
                    HapticFeedback.lightImpact();
                    saveUserSelection('quantity', quantity);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Icon(Icons.remove, color: Colors.white, size: 20),
                ),
              ),
              // Current quantity display
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  quantity.toString(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              // Increase quantity button
              GestureDetector(
                onTap: () {
                  setState(() => quantity++);
                  HapticFeedback.lightImpact();
                  saveUserSelection('quantity', quantity);
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Icon(Icons.add, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Builds expandable product description section
  // Shows product details with option to expand for full text or collapse
  // Handles long descriptions by limiting lines and providing "Learn More" button
  bool _isDescriptionExpanded = false; // Tracks description expanded state

  Widget buildDescription() {
    final fullDescription = widget.product.itemDescription.isNotEmpty
        ? widget.product.itemDescription
        : ''; // Use product description or empty string

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Description',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),

              // Show "Learn More" only for long descriptions when collapsed
              if (fullDescription.length > 100 && !_isDescriptionExpanded)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isDescriptionExpanded = true; // Expand description
                    });
                  },
                  child: Text(
                    'Learn More',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.orange,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            fullDescription,
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withValues(alpha: 0.8),
              height: 1.5,
            ),
            maxLines: _isDescriptionExpanded
                ? null // Show all lines when expanded
                : 3, // Limit to 3 lines when collapsed
            overflow: _isDescriptionExpanded
                ? TextOverflow.visible
                : TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          // Show "Show Less" button when description is expanded
          if (_isDescriptionExpanded)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isDescriptionExpanded = false; // Collapse description
                    });
                  },
                  child: Text(
                    'Show Less',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.orange,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // Builds bottom action buttons for Add to Cart and Buy Now
  // Handles complete cart functionality with proper image handling and Firebase storage
  // Navigates to cart or checkout screens with appropriate animations and feedback
  Widget buildBottomButtons() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Add to Cart button with complete cart functionality
          Expanded(
            child: GestureDetector(
              onTap: () async {
                try {
                  HapticFeedback.mediumImpact(); // Strong haptic feedback

                  // Determine correct image URL for cart item
                  String imageUrl = '';
                  if (productDisplayUrl != null &&
                      productDisplayUrl!.isNotEmpty) {
                    imageUrl = productDisplayUrl!; // Use converted Firebase URL
                  } else if (widget.product.itemImagePath.isNotEmpty) {
                    imageUrl =
                        widget.product.itemImagePath; // Use original path
                  } else {
                    imageUrl = ''; // No image available
                  }

                  debugPrint('Adding to cart with imageUrl: $imageUrl');

                  // ✅ FIXED: Create cart item with ALL necessary data including shopId
                  final cartItem = CartItem(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    productId:
                        widget.product.id ??
                        DateTime.now().millisecondsSinceEpoch.toString(),
                    name: widget.product.itemBrand.isNotEmpty
                        ? widget.product.itemBrand
                        : 'Product',
                    category: widget.product.itemType.isNotEmpty
                        ? widget.product.itemType
                        : 'Outerwear Men',
                    price: double.tryParse(widget.product.itemPrice) ?? 0.0,
                    quantity: quantity,
                    imageUrl: imageUrl, // Proper image URL handling
                    shopId:
                        widget.product.id ??
                        'unknown_shop', // ✅ ADDED: Required shopId parameter
                  );

                  debugPrint(
                    'CartItem created: ${cartItem.name} - ${cartItem.imageUrl}',
                  );

                  // Save cart item to Firebase for persistence
                  final uid = FirebaseAuth.instance.currentUser?.uid;
                  if (uid != null) {
                    await FirebaseFirestore.instance
                        .collection('carts')
                        .doc(uid)
                        .collection('items')
                        .doc(cartItem.id)
                        .set({
                          'productId': cartItem.productId,
                          'itemBrand': cartItem.name,
                          'itemType': cartItem.category,
                          'itemPrice': cartItem.price.toString(),
                          'quantity': cartItem.quantity,
                          'itemImagePath': imageUrl, // Primary image field
                          'imageUrl': imageUrl, // Backup image field
                          'shopId': cartItem
                              .shopId, // ✅ ADDED: Save shopId to Firebase
                          'addedAt': FieldValue.serverTimestamp(),
                        });

                    debugPrint('Saved to Firebase with image: $imageUrl');
                  }

                  // Also save using existing controller method
                  await controller.addToCart(widget.product);

                  // Track add to cart interaction for analytics
                  await saveProductInteraction('addedtocart', {
                    'cartItemId': cartItem.id,
                    'finalPrice': cartItem.price * cartItem.quantity,
                  });

                  // Navigate to cart screen with smooth animation
                  if (mounted) {
                    Navigator.push(
                      context,
                      PageRouteBuilder(
                        pageBuilder: (context, animation, secondaryAnimation) =>
                            MyCartScreen(
                              initialItems: [cartItem],
                            ), // Pass cart item
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(0.0, 1.0), // Slide up
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic,
                                      ),
                                    ),
                                child: child,
                              );
                            },
                        transitionDuration: const Duration(milliseconds: 400),
                      ),
                    );
                  }

                  // Show success message
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Added to Cart!'),
                      backgroundColor: Color(0xFF4CAF50),
                    ),
                  );
                } catch (e) {
                  debugPrint('Error adding to cart: $e');
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: Container(
                height: 56,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.2),
                      Colors.white.withValues(alpha: 0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add, color: Colors.white, size: 24),
                    SizedBox(width: 8),
                    Text(
                      'Add To Cart',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Buy Now button for direct checkout - rest remains same...
          Expanded(
            child: GestureDetector(
              onTap: () async {
                HapticFeedback.mediumImpact();

                // Track direct purchase analytics
                await saveProductInteraction('buynowclicked', {
                  'directPurchase': true,
                  'totalAmount':
                      (double.tryParse(widget.product.itemPrice) ?? 0.0) *
                      quantity,
                });

                if (!mounted) return;

                // Navigate to checkout screen with slide animation
                Navigator.push(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        CheckoutScreen1(items: [widget.product]),
                    transitionsBuilder:
                        (context, animation, secondaryAnimation, child) {
                          return SlideTransition(
                            position:
                                Tween<Offset>(
                                  begin: const Offset(
                                    1.0,
                                    0.0,
                                  ), // Slide from right
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.easeInOutCubic,
                                  ),
                                ),
                            child: child,
                          );
                        },
                    transitionDuration: const Duration(milliseconds: 400),
                  ),
                );
              },
              child: Container(
                height: 56,
                margin: const EdgeInsets.only(left: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.orange, Colors.orange.shade700],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.orange.withValues(alpha: 0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shopping_bag, color: Colors.white, size: 24),
                    SizedBox(width: 8),
                    Text(
                      'Buy Now',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Shows modal bottom sheet with multiple sharing options
  // Provides text sharing, image sharing, link copying, and WhatsApp sharing
  // Uses share controller to handle different sharing methods and track usage
  void _showShareOptions(BuildContext context) {
    HapticFeedback.lightImpact();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xff0F2027),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(25),
              topRight: Radius.circular(25),
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle bar
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              const SizedBox(height: 20),

              // Bottom sheet title
              Text(
                'Share Product',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 20),

              // Sharing options list
              Column(
                children: [
                  _buildShareOption(
                    icon: Icons.share,
                    title: 'Share as Text',
                    subtitle: 'Share product details',
                    onTap: () {
                      Navigator.pop(context);
                      ShareController.shareProduct(widget.product, context);
                    },
                  ),

                  _buildShareOption(
                    icon: Icons.image,
                    title: 'Share with Image',
                    subtitle: 'Include product image',
                    onTap: () {
                      Navigator.pop(context);
                      ShareController.shareProductWithImage(
                        widget.product,
                        context,
                      );
                    },
                  ),

                  _buildShareOption(
                    icon: Icons.link,
                    title: 'Copy Link',
                    subtitle: 'Copy shareable link',
                    onTap: () async {
                      Navigator.pop(context);
                      final link = await ShareController.createShareableLink(
                        widget.product,
                      );
                      await Clipboard.setData(ClipboardData(text: link));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Link copied to clipboard!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                  ),

                  _buildShareOption(
                    icon: Icons.chat,
                    title: 'Share via WhatsApp',
                    subtitle: 'Direct WhatsApp share',
                    onTap: () {
                      Navigator.pop(context);
                      ShareController.shareViaWhatsApp(widget.product, context);
                    },
                  ),
                ],
              ),

              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  // Helper method to build individual share option list items
  // Creates consistent styling for each sharing option with icon, title, and subtitle
  // Used by share options bottom sheet to display different sharing methods
  Widget _buildShareOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        tileColor: Colors.white.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
        ),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.orange, size: 24),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          color: Colors.white.withValues(alpha: 0.5),
          size: 16,
        ),
      ),
    );
  }
}
