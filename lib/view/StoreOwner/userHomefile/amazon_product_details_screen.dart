import 'dart:io';

import 'package:advisor_app/controller/tryoncontroller/product_controller.dart';
import 'package:advisor_app/model/amazon_affiliate_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';

// This screen shows detailed information about Amazon affiliate products with virtual try-on feature
// It integrates AI-powered try-on functionality, product details display, and Amazon purchasing
// Users can view product info, try on clothes virtually, and navigate to Amazon for purchase
class AmazonProductDetailsScreen extends StatefulWidget {
  final AmazonAffiliateModel
  product; // Amazon product data passed from previous screen

  const AmazonProductDetailsScreen({super.key, required this.product});

  @override
  State<AmazonProductDetailsScreen> createState() =>
      _AmazonProductDetailsScreenState();
} // End of AmazonProductDetailsScreen class

// State class that manages Amazon product display, virtual try-on processing, and user interactions
// Handles image selection, AI processing, product details display, and affiliate link tracking
// Provides complete Amazon affiliate shopping experience with try-on capabilities
class _AmazonProductDetailsScreenState
    extends State<AmazonProductDetailsScreen> {
  // Controllers for AI-powered virtual try-on functionality
  final ProductController controller =
      ProductController(); // Manages AI try-on API calls
  final ImagePicker picker =
      ImagePicker(); // Handles camera/gallery image selection

  // Variables to store virtual try-on processing state and results
  XFile? userImage; // User's selected photo for try-on processing
  String? generatedImageUrl; // AI-generated try-on result image URL
  bool isLoading = false; // Shows loading spinner during AI processing
  bool showTryOnResult = false; // Controls visibility of try-on result section
  String? errorMessage; // Displays error messages to user
  String? statusMessage; // Shows real-time AI processing status updates

  // Main build method that creates the complete Amazon product details screen UI
  // Uses gradient background matching app theme and includes all product sections
  // Integrates try-on functionality, product details, and purchase options
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff0F2027), // Dark theme background
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            // App's signature gradient theme
            colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(), // Top navigation with back and share buttons
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProductImageSection(), // Main product image with try-on button
                      // User Selected Image Section - shown only when user selects photo
                      if (userImage != null) _buildUserImageSection(),

                      // Try-On Result Section - shown only when AI generates result
                      if (showTryOnResult && generatedImageUrl != null)
                        _buildTryOnResultSection(),

                      Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildProductTitle(), // Product brand and name
                            const SizedBox(height: 20),
                            _buildPriceSection(), // Sale price, original price, discount
                            const SizedBox(height: 20),
                            _buildProductDetails(), // Category, size, color, ASIN details
                            const SizedBox(height: 20),
                            _buildDescription(), // Full product description
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _buildBottomButtons(), // Buy on Amazon button
            ],
          ),
        ),
      ),
    );
  } // End of build method

  // Creates top navigation bar with back button, title, and share button
  // Provides clear navigation and sharing functionality for Amazon products
  // Uses semi-transparent containers matching the app's design theme
  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back navigation button
          GestureDetector(
            onTap: () => Navigator.pop(context), // Return to previous screen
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
            'Product Details',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          // Share button for sharing Amazon product
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: const Icon(Icons.share, color: Colors.white, size: 24),
          ),
        ],
      ),
    );
  } // End of _buildAppBar method

  // Creates main product image section with Amazon rating badge and virtual try-on entry point
  // Shows product image with rating overlay and prominent try-on button for AI functionality
  // Handles image loading errors gracefully with fallback icon
  Widget _buildProductImageSection() {
    return SizedBox(
      height: 450,
      child: Stack(
        children: [
          // Main Amazon product image container
          Container(
            width: double.infinity,
            height: 450,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.white, Color(0xFFF8F9FA)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.network(
                widget.product.imageUrl, // Amazon product image URL
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Icon(Icons.image, size: 50, color: Colors.grey),
                ),
              ),
            ),
          ),
          // Amazon rating badge positioned at top-left corner
          Positioned(
            top: 15,
            left: 35,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star, color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    widget.product.amazonRating, // Amazon star rating
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Virtual try-on button positioned at bottom-right for easy access
          Positioned(
            bottom: 20,
            right: 40,
            child: GestureDetector(
              onTap: _showImageSelectionDialog, // Open image selection dialog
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
                      'Virtual Try-On',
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
  } // End of _buildProductImageSection method

  // Shows user's selected image with AI try-on processing button and real-time status
  // Displays user photo in styled container with processing controls and status messages
  // Includes loading states and error handling for smooth user experience
  Widget _buildUserImageSection() {
    return Container(
      height: 400,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Stack(
        children: [
          // User selected image display container
          Container(
            width: double.infinity,
            height: 450,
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
          // "Your Photo" label badge to identify user's image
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
          // AI try-on processing button with loading states
          Positioned(
            bottom: 70,
            right: 20,
            child: GestureDetector(
              onTap: isLoading
                  ? null
                  : _onTryOnPressed, // Disable during processing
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
          // Real-time AI processing status message display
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
  } // End of _buildUserImageSection method

  // Shows AI-generated virtual try-on result with save and share functionality
  // Displays generated image in styled container with action buttons
  // Includes close button to hide result and return to normal product view
  Widget _buildTryOnResultSection() {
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
          // Header row with title and close button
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
          // AI-generated try-on result image display
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Image.network(
              generatedImageUrl!,
              height: 300,
              width: double.infinity,
              fit: BoxFit.fill,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 300,
                color: Colors.grey[300],
                child: const Center(child: Icon(Icons.broken_image, size: 48)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Action buttons for save and share functionality
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.download, size: 20),
                  label: const Text('Save'),
                  onPressed: () {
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
  } // End of _buildTryOnResultSection method

  // Creates product title section displaying Amazon brand and product name
  // Shows brand in smaller text above main product name for clear hierarchy
  // Uses styled container matching app theme for consistent design
  Widget _buildProductTitle() {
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
          Text(
            widget.product.brand, // Amazon product brand name
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.product.productName, // Full Amazon product name
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  } // End of _buildProductTitle method

  // Creates price section showing current sale price, original price, and discount percentage
  // Displays prices in Indian rupees with strikethrough for original price
  // Calculates and shows discount percentage in red badge for visual appeal
  Widget _buildPriceSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          // Current sale price in green color
          Text(
            '₹${widget.product.salePrice}',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          const SizedBox(width: 12),
          // Original price and discount badge (only if different from sale price)
          if (widget.product.originalPrice != widget.product.salePrice) ...[
            Text(
              '₹${widget.product.originalPrice}',
              style: TextStyle(
                fontSize: 18,
                color: Colors.white.withValues(alpha: 0.6),
                decoration: TextDecoration
                    .lineThrough, // Strikethrough for original price
              ),
            ),
            const SizedBox(width: 8),
            // Discount percentage calculation and display
            if (double.tryParse(widget.product.originalPrice) != null &&
                double.tryParse(widget.product.salePrice) != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${(((double.parse(widget.product.originalPrice) - double.parse(widget.product.salePrice)) / double.parse(widget.product.originalPrice)) * 100).round()}% OFF',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  } // End of _buildPriceSection method

  // Creates product details section showing category, size, color, gender, and Amazon ASIN
  // Displays Amazon-specific product information in organized rows
  // Uses helper method to create consistent formatting for all detail rows
  Widget _buildProductDetails() {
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
            'Product Details',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          // Individual detail rows using helper method
          _buildDetailRow('Category', widget.product.category),
          _buildDetailRow('Size', widget.product.size),
          _buildDetailRow('Color', widget.product.color),
          _buildDetailRow('Gender', widget.product.gender),
          _buildDetailRow(
            'ASIN',
            widget.product.amazonASIN,
          ), // Amazon Standard Identification Number
        ],
      ),
    );
  } // End of _buildProductDetails method

  // Helper method to create individual detail rows with consistent formatting
  // Creates label-value pairs for product information display
  // Used by _buildProductDetails to maintain uniform appearance
  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label section with fixed width for alignment
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
          // Value section that expands to fill remaining space
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  } // End of _buildDetailRow method

  // Creates full-width product description section with Amazon product details
  // Shows complete product description or fallback message if not available
  // Uses consistent styling with other product information sections
  Widget _buildDescription() {
    return SizedBox(
      width: double.infinity, // Ensures full width container
      child: Container(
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
              'Description',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity, // Ensures full width for description text
              child: Text(
                widget.product.productDescription.isNotEmpty
                    ? widget.product.productDescription
                    : 'No description available for this product.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.8),
                  height: 1.5, // Line height for better readability
                ),
              ),
            ),
          ],
        ),
      ),
    );
  } // End of _buildDescription method

  // Creates bottom purchase button linking to Amazon affiliate URL
  // Provides prominent call-to-action for Amazon purchase with affiliate tracking
  // Uses orange color matching Amazon's branding for familiarity
  Widget _buildBottomButtons() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed: _openAmazonProduct, // Open Amazon affiliate link
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange, // Amazon-style orange color
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Buy on Amazon',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  } // End of _buildBottomButtons method

  // Shows modal dialog for selecting image source (camera or gallery) for virtual try-on
  // Provides two options: take new photo with camera or select from device gallery
  // Uses styled dialog matching app theme with clear option descriptions
  void _showImageSelectionDialog() {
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
              // Camera option with blue icon and description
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
                  _pickUserImage(ImageSource.camera); // Use device camera
                },
              ),
              const SizedBox(height: 10),
              // Gallery option with green icon and description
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
                  _pickUserImage(ImageSource.gallery); // Use device gallery
                },
              ),
            ],
          ),
        ),
      ),
    );
  } // End of _showImageSelectionDialog method

  // Handles image selection from camera or gallery with proper error handling
  // Compresses and resizes images for optimal AI processing performance
  // Resets previous try-on results when new image is selected
  Future<void> _pickUserImage(ImageSource source) async {
    try {
      final XFile? pickedImage = await picker.pickImage(
        source: source, // Camera or gallery source
        maxWidth: 1024, // Limit width for faster AI processing
        maxHeight: 1024, // Limit height for faster AI processing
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
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Error picking image: $e';
      });
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error picking image: $e')));
    }
  } // End of _pickUserImage method

  // Processes AI-powered virtual try-on using user image and Amazon product image
  // Calls external AI API to generate realistic clothing try-on results
  // Shows real-time processing status and handles success/error cases
  Future<void> _onTryOnPressed() async {
    if (userImage == null) return; // Exit if no user image selected

    setState(() {
      isLoading = true; // Show loading spinner
      errorMessage = null; // Clear previous errors
      statusMessage = 'Starting generation...'; // Show initial status
      generatedImageUrl = null; // Clear previous result
    });

    try {
      // Call AI API to generate virtual try-on image
      final result = await controller.generateTryOnImage(
        File(userImage!.path), // User's photo file
        widget.product.imageUrl, // Amazon product image URL
        'upperbody', // Type of clothing for AI processing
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
          generatedImageUrl = result.generatedImageUrl; // Show AI result
          statusMessage = 'Generation completed successfully!';
          errorMessage = null;
          showTryOnResult = true; // Display result section
        } else {
          errorMessage = result?.message ?? 'Failed to generate try-on image.';
          statusMessage = null;
        }
        isLoading = false; // Hide loading spinner
      });

      // Auto-hide success message after 3 seconds for clean UI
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
    }
  } // End of _onTryOnPressed method

  // Opens Amazon product page in external browser and tracks affiliate clicks
  // Provides haptic feedback for better user experience
  // Records click analytics in Firebase for affiliate performance tracking
  Future<void> _openAmazonProduct() async {
    try {
      HapticFeedback.lightImpact(); // Provide tactile feedback

      final url = Uri.parse(
        widget.product.affiliateUrl,
      ); // Amazon affiliate link
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);

        // Track affiliate click for analytics and commission tracking
        await FirebaseFirestore.instance.collection('affiliate_clicks').add({
          'productId': widget.product.id,
          'productName': widget.product.productName,
          'asin': widget.product.amazonASIN,
          'userId': 'user_id_placeholder', // Replace with actual user ID
          'timestamp': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Error opening Amazon product: $e');
    }
  } // End of _openAmazonProduct method
} // End of _AmazonProductDetailsScreenState class
