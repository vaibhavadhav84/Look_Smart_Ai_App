import 'package:advisor_app/controller/amazon_affiliate_admin_controller.dart';
import 'package:advisor_app/model/amazon_affiliate_model.dart';
import 'package:advisor_app/view/StoreOwner/userHomefile/amazon_product_details_screen.dart';
import 'package:flutter/material.dart';

// This screen displays a comprehensive list of Amazon affiliate products with advanced filtering
// It provides search functionality, category filtering, and smooth animations for better UX
// Users can browse products by category, search by name/brand, and view detailed product info
class AmazonProductsPage extends StatefulWidget {
  // Optional category filter parameter - when user clicks category banner, this gets set
  // Allows direct navigation to specific product categories from home screen
  final String? categoryFilter;

  const AmazonProductsPage({super.key, this.categoryFilter});

  @override
  State<AmazonProductsPage> createState() => _AmazonProductsPageState();
} // End of AmazonProductsPage class

// State class managing Amazon products display, search, filtering, and user interactions
// Handles real-time product filtering, smooth animations, and navigation to product details
// Integrates with Firebase to load products and track affiliate link clicks for analytics
class _AmazonProductsPageState extends State<AmazonProductsPage>
    with TickerProviderStateMixin {
  // Main controller for fetching Amazon affiliate products from Firebase database
  // Manages all product-related operations including loading, filtering, and click tracking
  final AmazonAffiliateAdminController _controller =
      AmazonAffiliateAdminController();

  // Animation controllers for creating smooth and professional page transitions
  // These provide elegant entry animations that enhance user experience
  late AnimationController _fadeController; // Controls opacity fade-in effect
  late AnimationController
  _slideController; // Controls slide-up entrance effect
  late Animation<double> _fadeAnimation; // Fade animation configuration
  late Animation<Offset> _slideAnimation; // Slide animation configuration

  // Product data storage lists for efficient filtering and display
  List<AmazonAffiliateModel> allProducts =
      []; // Complete list of all active products
  List<AmazonAffiliateModel> filteredProducts =
      []; // Filtered products based on search/category

  // Current filter state - tracks which category is selected for filtering
  String selectedCategory = 'all'; // Default shows all products

  // Search functionality controller - manages user input for product search
  final TextEditingController searchController = TextEditingController();

  // Loading state management - shows progress indicator during data fetching
  bool isLoading = true;

  // Available product categories for filtering - matches Amazon product categories
  final List<String> categories = [
    'all', // Show all products
    'shirts', // Dress shirts category
    't-shirts', // Casual t-shirts category
    'hoodies', // Hoodie sweatshirts category
    'sweatshirts', // General sweatshirts category
    'jeans', // Denim pants category
  ];

  // Initialization method that runs when page is first created
  // Sets up animations, loads products, and applies initial category filter from navigation
  @override
  void initState() {
    super.initState();
    _setupAnimations(); // Initialize smooth page entry animations
    _loadProducts(); // Start loading products from Firebase database

    // Apply category filter if user navigated from specific category banner
    if (widget.categoryFilter != null && widget.categoryFilter != 'all') {
      selectedCategory = widget.categoryFilter!;
    }
  } // End of initState method

  // Creates smooth and professional page entry animations
  // Sets up both fade-in and slide-up effects for elegant user experience
  // Animation timing is optimized to feel natural and not overwhelming
  void _setupAnimations() {
    // Fade animation controller - manages opacity transition from 0 to 1
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800), // 0.8 second fade duration
      vsync: this,
    );

    // Slide animation controller - manages vertical position transition
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600), // 0.6 second slide duration
      vsync: this,
    );

    // Configure smooth fade animation with easing curves
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut, // Smooth acceleration and deceleration
    );

    // Configure slide animation from bottom to final position
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.5), // Start 50% below final position
      end: Offset.zero, // End at normal position
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    // Start both animations simultaneously for layered effect
    _fadeController.forward();
    _slideController.forward();
  } // End of _setupAnimations method

  // Loads all Amazon affiliate products from Firebase database with real-time updates
  // Filters out inactive products and applies current search/category filters
  // Handles loading states and errors gracefully for better user experience
  Future<void> _loadProducts() async {
    try {
      setState(() => isLoading = true); // Show loading indicator

      // Listen to real-time product updates from Firebase
      _controller.getAllAmazonProducts().listen((products) {
        setState(() {
          // Only include active products in the display list
          allProducts = products.where((product) => product.isActive).toList();
          _filterProducts(); // Apply current filters to loaded products
          isLoading = false; // Hide loading indicator
        });
      });
    } catch (e) {
      setState(() => isLoading = false); // Hide loading on error
      debugPrint('Error loading products: $e');
    }
  } // End of _loadProducts method

  // Applies search and category filters to products list for refined display
  // Searches both product name and brand for comprehensive results
  // Case-insensitive matching for better user experience
  void _filterProducts() {
    filteredProducts = allProducts.where((product) {
      // Category filter check - 'all' shows everything, otherwise exact category match
      final matchesCategory =
          selectedCategory == 'all' ||
          product.category.toLowerCase() == selectedCategory.toLowerCase();

      // Search filter check - searches in both product name and brand
      final matchesSearch =
          searchController.text.isEmpty ||
          product.productName.toLowerCase().contains(
            searchController.text.toLowerCase(),
          ) ||
          product.brand.toLowerCase().contains(
            searchController.text.toLowerCase(),
          );

      // Product must match both category and search criteria
      return matchesCategory && matchesSearch;
    }).toList();
  } // End of _filterProducts method

  // Future<void> _openAmazonProduct(AmazonAffiliateModel product) async {
  //   try {
  //     HapticFeedback.lightImpact(); // Provide tactile feedback to user

  //     final url = Uri.parse(product.affiliateUrl);
  //     if (await canLaunchUrl(url)) {
  //       await launchUrl(url, mode: LaunchMode.externalApplication);

  //       // Track affiliate click for commission and analytics purposes
  //       await FirebaseFirestore.instance.collection('affiliate_clicks').add({
  //         'productId': product.id,
  //         'productName': product.productName,
  //         'asin': product.amazonASIN,
  //         'userId': 'user_id_placeholder', // Replace with actual user ID
  //         'timestamp': FieldValue.serverTimestamp(),
  //       });
  //     }
  //   } catch (e) {
  //     debugPrint('Error opening Amazon product: $e');
  //   }
  // }

  // Cleanup method that disposes of controllers to prevent memory leaks
  // Called automatically when page is destroyed or user navigates away
  // Important for app performance and resource management
  @override
  void dispose() {
    _fadeController.dispose(); // Clean up fade animation controller
    _slideController.dispose(); // Clean up slide animation controller
    searchController.dispose(); // Clean up search text controller
    super.dispose();
  } // End of dispose method

  // Main UI building method that creates the complete products page layout
  // Uses responsive design to adapt to different screen sizes (phone/tablet)
  // Applies gradient background and smooth animations for professional appearance
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLarge = screenWidth > 600; // Determine if device is tablet/desktop

    return Scaffold(
      backgroundColor: const Color(0xff0F2027), // Dark theme background
      appBar: _buildAppBar(), // Top navigation bar
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation, // Apply fade-in animation
          child: SlideTransition(
            position: _slideAnimation, // Apply slide-up animation
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  // App's signature gradient background
                  colors: [
                    Color(0xff0F2027),
                    Color(0xff203A43),
                    Color(0xff2C5364),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : Column(
                      children: [
                        _buildSearchSection(isLarge), // Search input section
                        _buildCategoryFilter(
                          isLarge,
                        ), // Category filter buttons
                        _buildStatsSection(isLarge), // Product count statistics
                        Flexible(
                          child: _buildProductsGrid(isLarge),
                        ), // Products grid
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  } // End of build method

  // Creates top navigation bar with back button and page title
  // Uses consistent styling with app theme and clear navigation affordance
  // Title clearly indicates this is the Amazon products section
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xff0F2027), // Match page background
      elevation: 0, // Flat design without shadow
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
        onPressed: () => Navigator.pop(context), // Return to previous screen
      ),
      title: const Text(
        'Amazon Products',
        style: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      centerTitle: true, // Center the title for better visual balance
    );
  } // End of _buildAppBar method

  // Creates search input section with real-time filtering capability
  // Features search icon, clear button, and placeholder text for guidance
  // Applies filters immediately as user types for instant results
  Widget _buildSearchSection(bool isLarge) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: Colors.white, // White background for contrast
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: searchController,
        onChanged: (value) {
          setState(() {
            _filterProducts(); // Apply filters immediately on text change
          });
        },
        style: const TextStyle(fontSize: 16),
        decoration: InputDecoration(
          hintText: 'Search products, brands...', // User guidance
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          // Show clear button only when text is present
          suffixIcon: searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    searchController.clear();
                    setState(() {
                      _filterProducts(); // Clear filters when search is cleared
                    });
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none, // Clean borderless design
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  } // End of _buildSearchSection method

  // Creates horizontal scrollable category filter buttons for easy product filtering
  // Highlights selected category and updates products list immediately when tapped
  // Uses orange accent color to match app branding and Amazon theme
  Widget _buildCategoryFilter(bool isLarge) {
    return Container(
      height: 60,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal, // Horizontal scrolling for categories
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = category == selectedCategory;

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedCategory = category;
                _filterProducts(); // Apply category filter immediately
              });
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                // Orange for selected, semi-transparent for unselected
                color: isSelected
                    ? Colors.orange
                    : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: isSelected
                      ? Colors.orange
                      : Colors.white.withValues(alpha: 0.3),
                ),
              ),
              child: Center(
                child: Text(
                  category == 'all' ? 'All Products' : category.toUpperCase(),
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  } // End of _buildCategoryFilter method

  // Creates statistics section showing filtered product count and category info
  // Displays "Amazon Exclusive" badge to emphasize affiliate partnership
  // Provides clear feedback about current filter results to users
  Widget _buildStatsSection(bool isLarge) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Dynamic product count based on current filters
              Text(
                '${filteredProducts.length} Products Found',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              // Current category display
              Text(
                selectedCategory == 'all'
                    ? 'All Categories'
                    : selectedCategory.toUpperCase(),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
            ],
          ),
          // Amazon branding badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.orange, // Amazon brand color
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Amazon Exclusive',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  } // End of _buildStatsSection method

  // Creates responsive grid layout to display filtered products efficiently
  // Uses different column counts for phone vs tablet for optimal viewing
  // Shows empty state with helpful message when no products match filters
  Widget _buildProductsGrid(bool isLarge) {
    if (filteredProducts.isEmpty) {
      return _buildEmptyState(); // Show empty state if no products found
    }

    return GridView.builder(
      shrinkWrap: true, // Only use necessary space
      physics: const ClampingScrollPhysics(), // Smooth scrolling behavior
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isLarge ? 3 : 2, // 3 columns for tablets, 2 for phones
        childAspectRatio: 0.75, // Height:width ratio for product cards
        crossAxisSpacing: 12, // Horizontal space between cards
        mainAxisSpacing: 12, // Vertical space between cards
      ),
      itemCount: filteredProducts.length,
      itemBuilder: (context, index) {
        final product = filteredProducts[index];
        return _buildProductCard(
          product,
          isLarge,
        ); // Create individual product card
      },
    );
  } // End of _buildProductsGrid method

  // Creates individual product card with image, brand, and title
  // Optimized layout with proper text overflow handling and image error states
  // Tappable card navigates to detailed product view with smooth transition
  Widget _buildProductCard(AmazonAffiliateModel product, bool isLarge) {
    return GestureDetector(
      onTap: () {
        // Navigate to detailed product page when card is tapped
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AmazonProductDetailsScreen(product: product),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white, // Clean white background
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 4), // Subtle shadow for depth
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image section - takes most of the card space (75%)
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                  child: Image.network(
                    product.imageUrl, // Amazon product image
                    fit: BoxFit
                        .cover, // Fill container while maintaining aspect ratio
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.grey[200],
                      child: const Icon(
                        Icons.image,
                        size: 40,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Product information section - compact text area (25%)
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Brand name with proper text sizing and overflow handling
                    Flexible(
                      child: Text(
                        product.brand,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis, // Handle long brand names
                      ),
                    ),

                    // Small spacing between brand and product title
                    const SizedBox(height: 2),

                    // Product title with multi-line support and overflow handling
                    Flexible(
                      flex: 2, // Takes more space for longer product names
                      child: Text(
                        product.productName,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          height: 1.2, // Improved line height for readability
                        ),
                        maxLines: 2, // Allow up to 2 lines for product name
                        overflow:
                            TextOverflow.ellipsis, // Handle long product names
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  } // End of _buildProductCard method

  // Creates empty state display when no products match current filters
  // Provides helpful guidance to users on how to find products
  // Uses friendly messaging and clear visual hierarchy
  Widget _buildEmptyState() {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Large shopping bag icon for visual context
            Icon(
              Icons.shopping_bag_outlined,
              size: 80,
              color: Colors.white.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            // Clear "no products" message
            Text(
              'No Products Found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 8),
            // Helpful suggestions for finding products
            Text(
              'Try searching with different keywords\nor select another category',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  } // End of _buildEmptyState method
} // End of _AmazonProductsPageState class
