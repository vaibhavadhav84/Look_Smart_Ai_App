import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:advisor_app/data/models/shop_item_model.dart';
import 'package:advisor_app/features/customer/shop/product_details_screen.dart';

// This page shows all products that user has marked as favorites
// It displays favorite products in a list with options to view details or remove from favorites
// Users can refresh the list and navigate back to main shop page
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

// State class that manages favorites page data, animations, and user interactions
// Handles loading favorites from Firebase, removing items, and refreshing the list
// Includes smooth animations and responsive design for different screen sizes
class _FavoritesPageState extends State<FavoritesPage>
    with TickerProviderStateMixin {
  // Firebase instances for user authentication and database operations
  FirebaseAuth auth = FirebaseAuth.instance; // Manages user login/logout
  FirebaseFirestore firestore =
      FirebaseFirestore.instance; // Database operations

  // List to store all favorite products loaded from Firebase
  List<Shopmodel> favoriteProducts = []; // Holds user's favorite product data
  bool isLoading = true; // Shows loading spinner while fetching data

  // Animation controllers for smooth page entry transitions
  late AnimationController _fadeController; // Controls fade-in effect
  late AnimationController _slideController; // Controls slide-up effect
  late Animation<double> _fadeAnimation; // Fade animation configuration
  late Animation<Offset> _slideAnimation; // Slide animation configuration

  // Runs when page loads - sets up animations and loads favorite products from Firebase
  // This ensures smooth page entry and displays user's saved favorites immediately
  @override
  void initState() {
    super.initState();
    _initAnimations(); // Set up page entry animations
    loadFavoriteProducts(); // Load user's favorites from Firebase database
  }

  // Sets up fade and slide animations for smooth page entry effect
  // Creates professional-looking transitions when user opens favorites page
  // Animation durations are optimized for good user experience
  void _initAnimations() {
    // Fade animation controller - controls opacity transition
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1000), // 1 second fade duration
      vsync: this,
    );

    // Slide animation controller - controls vertical slide transition
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 800), // 0.8 second slide duration
      vsync: this,
    );

    // Configure fade animation with smooth easing curve
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut, // Smooth fade in/out curve
    );

    // Configure slide animation from bottom to center position
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.5), // Start 50% below center
      end: Offset.zero, // End at center position
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    // Start both animations when page loads
    _fadeController.forward();
    _slideController.forward();
  }

  // Cleans up animation controllers when page is destroyed to prevent memory leaks
  // This is important for app performance and proper resource management
  @override
  void dispose() {
    _fadeController.dispose(); // Clean up fade animation
    _slideController.dispose(); // Clean up slide animation
    super.dispose();
  }

  // Loads user's favorite products from Firebase database
  // Searches through all shops and products to find items user has favorited
  // Updates UI with loading states and handles cases where no favorites exist
  void loadFavoriteProducts() async {
    // Get current user ID - needed to access user's personal favorites
    String? uid = auth.currentUser?.uid;
    if (uid == null) {
      setState(() {
        isLoading = false; // Stop loading if user not logged in
      });
      return;
    }

    // Get user's favorite product IDs from their preferences document
    DocumentSnapshot userPrefs = await firestore
        .collection('userPreferences')
        .doc(uid)
        .get();

    // Handle case where user has no preferences document yet
    if (!userPrefs.exists) {
      setState(() {
        isLoading = false; // Stop loading - no favorites found
      });
      return;
    }

    // Extract list of favorite product IDs from user preferences
    Map<String, dynamic> data = userPrefs.data() as Map<String, dynamic>;
    List<String> favoriteIds = List<String>.from(
      data['favoriteProducts'] ?? [], // Get favorites list or empty array
    );

    // Handle case where user has no favorite products saved
    if (favoriteIds.isEmpty) {
      setState(() {
        isLoading = false; // Stop loading - favorites list is empty
      });
      return;
    }

    // Search through all shops and products to find favorites
    List<Shopmodel> foundProducts = []; // List to collect favorite products
    QuerySnapshot shopsSnapshot = await firestore.collection('shops').get();

    // Loop through each shop to find favorite products
    for (QueryDocumentSnapshot shopDoc in shopsSnapshot.docs) {
      QuerySnapshot productsSnapshot = await firestore
          .collection('shops')
          .doc(shopDoc.id)
          .collection('products')
          .get();

      // Loop through each product in current shop
      for (QueryDocumentSnapshot productDoc in productsSnapshot.docs) {
        // Check if this product is in user's favorites list
        if (favoriteIds.contains(productDoc.id)) {
          Map<String, dynamic> productData =
              productDoc.data() as Map<String, dynamic>;

          // Create product model from Firebase data
          Shopmodel product = Shopmodel(
            id: productDoc.id,
            itemBrand: productData['brand'] ?? productData['name'] ?? 'Product',
            itemType: productData['category'] ?? 'Fashion Item',
            itemPrice: productData['price']?.toString() ?? '0',
            itemImagePath: productData['image'] ?? '',
            itemDescription: productData['description'] ?? '',
          );

          foundProducts.add(product); // Add to favorites list
        }
      }
    }

    // Update UI with loaded favorite products
    setState(() {
      favoriteProducts = foundProducts;
      isLoading = false; // Stop loading spinner
    });
  }

  // Removes product from user's favorites list in Firebase
  // Provides visual feedback and updates UI immediately for better user experience
  // Uses haptic feedback to confirm the removal action
  void removeFromFavorites(String productId) async {
    String? uid = auth.currentUser?.uid;
    if (uid == null) return; // Exit if user not logged in

    // Remove product ID from user's favorites array in Firebase
    await firestore.collection('userPreferences').doc(uid).update({
      'favoriteProducts': FieldValue.arrayRemove([productId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Update UI by removing product from local favorites list
    setState(() {
      favoriteProducts.removeWhere((product) => product.id == productId);
    });

    // Show confirmation message to user
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Removed from favorites!'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 2),
      ),
    );
  }

  // Refreshes favorites list by reloading data from Firebase
  // Useful when user returns from product details or wants fresh data
  // Shows loading state during refresh for better user feedback
  void refreshFavorites() {
    setState(() {
      isLoading = true; // Show loading spinner
      favoriteProducts.clear(); // Clear current list
    });
    loadFavoriteProducts(); // Reload from Firebase
  }

  // Main build method that creates the complete favorites page UI
  // Uses responsive design to adapt to different screen sizes (phone/tablet)
  // Includes animations, loading states, and empty state handling
  @override
  Widget build(BuildContext context) {
    // Get screen dimensions for responsive design
    final screenW = MediaQuery.of(context).size.width;
    final isLarge = screenW > 600; // Check if tablet/desktop screen
    final iconSize = isLarge ? 36.0 : 28.0; // Adjust icon sizes
    final titleFont = isLarge ? 34.0 : 22.0; // Adjust font sizes

    return Scaffold(
      backgroundColor: const Color(0xff0F2027), // Dark theme background
      body: Container(
        height: double.infinity,
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            // App's signature gradient background
            colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation, // Apply fade animation
            child: SlideTransition(
              position: _slideAnimation, // Apply slide animation
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top navigation row with back button and refresh button
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Back navigation button with styling matching app theme
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.arrow_back_ios_new,
                                color: Colors.white,
                                size: 20,
                              ),
                              onPressed: () {
                                HapticFeedback.lightImpact(); // Haptic feedback
                                Navigator.pop(
                                  context,
                                ); // Go back to previous screen
                              },
                            ),
                          ),

                          // Refresh button to reload favorites list
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                            child: IconButton(
                              icon: Icon(
                                Icons.refresh,
                                color: Colors.white,
                                size: iconSize,
                              ),
                              onPressed: () {
                                HapticFeedback.lightImpact(); // Haptic feedback
                                refreshFavorites(); // Reload favorites data
                              },
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),

                      // Animated title section with favorites count
                      _buildAnimatedTitle(titleFont),

                      const SizedBox(height: 24),

                      // Content section - shows loading, empty state, or favorites list
                      isLoading
                          ? _buildLoadingState() // Show loading spinner
                          : favoriteProducts.isEmpty
                          ? _buildEmptyFavorites() // Show empty state message
                          : buildFavoritesList(), // Show favorites list

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Builds animated title section with favorite icon and item count
  // Uses TweenAnimationBuilder for smooth slide-up animation effect
  // Shows total number of favorite items in a styled badge
  Widget _buildAnimatedTitle(double titleFont) {
    return TweenAnimationBuilder(
      duration: const Duration(milliseconds: 1200), // Animation duration
      tween: Tween<double>(begin: 0, end: 1), // Animation from 0 to 1
      builder: (context, double value, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)), // Slide up effect
          child: Opacity(
            opacity: value, // Fade in effect
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.1),
                    Colors.white.withValues(alpha: 0.05),
                  ],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  // Heart icon for favorites
                  Icon(
                    Icons.favorite,
                    color: Colors.white,
                    size: titleFont * 0.8,
                  ),
                  const SizedBox(width: 12),
                  // Page title text
                  Expanded(
                    child: Text(
                      'My Favorites',
                      style: TextStyle(
                        fontSize: titleFont,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  // Item count badge (only shown when favorites exist)
                  if (favoriteProducts.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.orange.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        '${favoriteProducts.length} Items',
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Builds loading state UI with spinner and message
  // Shown while app is fetching favorite products from Firebase
  // Provides visual feedback that data is being loaded
  Widget _buildLoadingState() {
    return Container(
      height: 300,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
            SizedBox(height: 20),
            Text(
              'Loading your favorites...',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Builds empty favorites state when user has no favorite products
  // Shows encouraging message and button to add favorites
  // Provides clear call-to-action for users to start using favorites feature
  Widget _buildEmptyFavorites() {
    return Container(
      width: double.infinity,
      height: 400,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Empty favorites icon
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(50),
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              child: Icon(
                Icons.favorite_border,
                size: 50,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
            SizedBox(height: 30),
            // Empty state title
            Text(
              'No Favorites Yet',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 15),
            // Encouraging message
            Text(
              'Start adding products to your favorites\nto see them here!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withValues(alpha: 0.7),
                height: 1.5,
              ),
            ),
            SizedBox(height: 40),
            // Call-to-action button
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context); // Go back to shop to add favorites
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blueAccent, Colors.blueAccent.shade700],
                  ),
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withValues(alpha: 0.3),
                      blurRadius: 15,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Text(
                  'Add to Favourite',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Builds the main favorites list container with all favorite products
  // Uses ListView.builder for efficient rendering of favorite items
  // Container styling matches the app's design theme
  Widget buildFavoritesList() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ListView.builder(
        shrinkWrap: true, // Only take needed space
        physics: NeverScrollableScrollPhysics(), // Disable inner scrolling
        padding: EdgeInsets.all(20),
        itemCount: favoriteProducts.length,
        itemBuilder: (context, index) {
          Shopmodel product = favoriteProducts[index];
          return buildFavoriteItem(product); // Build each favorite item
        },
      ),
    );
  }

  // Builds individual favorite product item card
  // Shows product image, name, category, price, and action buttons
  // Includes remove from favorites and view details functionality
  Widget buildFavoriteItem(Shopmodel product) {
    return Container(
      margin: EdgeInsets.only(bottom: 20), // Space between items
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, // White background for product cards
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Product image section
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(15),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: product.itemImagePath.isNotEmpty
                  ? Image.network(
                      product.itemImagePath,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        // Show default icon if image fails to load
                        return Container(
                          color: Colors.grey[200],
                          child: Icon(
                            Icons.image,
                            size: 40,
                            color: Colors.grey,
                          ),
                        );
                      },
                    )
                  : Container(
                      // Show default icon if no image URL
                      color: Colors.grey[200],
                      child: Icon(Icons.image, size: 40, color: Colors.grey),
                    ),
            ),
          ),

          SizedBox(width: 16),

          // Product details section
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product name and remove button row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        product.itemBrand.isNotEmpty
                            ? product.itemBrand
                            : 'Product',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // Remove from favorites button
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        removeFromFavorites(product.id!);
                      },
                      child: Container(
                        padding: EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.favorite,
                          color: Colors.red,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 6),

                // Product category
                Text(
                  product.itemType.isNotEmpty
                      ? product.itemType
                      : 'Fashion Item',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),

                SizedBox(height: 10),

                // Price and view button row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Product price
                    Text(
                      product.itemPrice.isNotEmpty
                          ? '₹${product.itemPrice}'
                          : '₹0',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                    // View product details button
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                ProductDetailsScreen(product: product),
                          ),
                        ).then((value) {
                          // Refresh favorites when returning from product details
                          loadFavoriteProducts();
                        });
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.visibility,
                              color: Colors.white,
                              size: 16,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'View',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
