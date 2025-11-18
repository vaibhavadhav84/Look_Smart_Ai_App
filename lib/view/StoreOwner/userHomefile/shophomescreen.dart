import 'package:advisor_app/controller/location_controller.dart';
import 'package:advisor_app/controller/tryoncontroller/product_controller.dart';
import 'package:advisor_app/model/carditem_model.dart';
import 'package:advisor_app/model/shop2_model.dart';

import 'package:advisor_app/view/StoreOwner/shopkeeperfolder/shopeproduct_page.dart';
import 'package:advisor_app/view/StoreOwner/userHomefile/amazone_product_page.dart';
import 'package:advisor_app/view/StoreOwner/userHomefile/shopping_card.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Main shop page widget class that extends StatefulWidget
class Shoppage extends StatefulWidget {
  const Shoppage({super.key, String? brandFilter});

  // Creates state object for this widget
  @override
  State<Shoppage> createState() => ShopPageState();
} // This class is end

// State class for Shoppage that handles all logic and UI
class ShopPageState extends State<Shoppage> with TickerProviderStateMixin {
  LocationController locationController = LocationController();
  ProductController productController = ProductController();
  Position? userLocation;
  String userAddress = 'Fetching location...';
  final TextEditingController _searchCtrl = TextEditingController();
  int cartItemCount = 0;
  List<CartItem> cartItems = [];

  // Animation Controllers
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Shops list (populated from Firestore)
  List<Shop> shops = [];
  List<Shop> nearbyShops = [];

  // Called when screen starts - initializes animations and loads data
  @override
  void initState() {
    super.initState();
    _initAnimations();
    fetchUserLocation();
    fetchShopsFromFirestore();
    _loadCartCount();
  } // This function is end

  // Sets up fade and slide animations for the page
  void _initAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _fadeController.forward();
    _slideController.forward();
  } // This function is end

  // Disposes animation controllers when widget is destroyed
  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  } // This function is end

  // Loads cart count from storage or sets default
  Future<void> _loadCartCount() async {
    // Load cart item count (placeholder - implement based on your cart logic)
    setState(() {
      cartItemCount = 3; // Example count
    });
  } // This function is end

  // Fetches all shops data from Firebase Firestore database
  Future<void> fetchShopsFromFirestore() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('shops').get();
      final loaded = snap.docs.map((d) {
        final data = d.data();
        return Shop(
          id: d.id,
          name: (data['name'] ?? d.id).toString(),
          image: (data['profileImage'] ?? data['image'] ?? '').toString(),
          city: (data['location'] ?? data['area'] ?? '').toString(),
          latitude: (data['latitude'] is num)
              ? (data['latitude'] as num).toDouble()
              : double.tryParse((data['latitude'] ?? '').toString()) ?? 0.0,
          longitude: (data['longitude'] is num)
              ? (data['longitude'] as num).toDouble()
              : double.tryParse((data['longitude'] ?? '').toString()) ?? 0.0,
          time: (data['time'] ?? '').toString(),

          // Enhanced fields - Add these to fix the error
          followersCount: (data['followersCount'] is num)
              ? (data['followersCount'] as num).toInt()
              : int.tryParse((data['followersCount'] ?? '0').toString()) ?? 0,

          ownerId: (data['ownerId'] ?? data['shopOwnerId'] ?? '').toString(),

          ownerPhone:
              (data['ownerPhone'] ??
                      data['phone'] ??
                      data['contactNumber'] ??
                      '')
                  .toString(),

          ownerEmail: (data['ownerEmail'] ?? data['email'] ?? '').toString(),

          followers: data['followers'] != null
              ? List<String>.from(data['followers'])
              : [],
        );
      }).toList();

      setState(() {
        shops = loaded;
      });

      // Re-run nearby filter now that shops are loaded
      filterNearbyShops();
    } catch (e) {
      debugPrint('fetchShopsFromFirestore error: $e');
    }
  } // This function is end

  // Gets user current location using GPS and converts to address
  void fetchUserLocation() async {
    Position? pos = await locationController.getCurrentLocation();

    if (pos != null) {
      String address = await locationController.getAddressFromLatLng(
        pos.latitude,
        pos.longitude,
      );

      setState(() {
        userLocation = pos;
        userAddress = address;
      });

      filterNearbyShops();
    } else {
      setState(() {
        userAddress = 'Location not available';
      });
    }
  } // This function is end

  // Filters shops based on search text entered by user
  List<Shop> get _filteredShops {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return shops;
    return shops.where((s) {
      return s.name.toLowerCase().contains(q) ||
          s.city.toLowerCase().contains(q) ||
          s.time.toLowerCase().contains(q);
    }).toList();
  } // This function is end

  // Finds shops within 5 KM radius from user location
  void filterNearbyShops() {
    if (userLocation == null) {
      setState(() {
        nearbyShops = [];
      });
      return;
    }

    nearbyShops = shops.where((shop) {
      double distanceInMeters = Geolocator.distanceBetween(
        userLocation!.latitude,
        userLocation!.longitude,
        shop.latitude,
        shop.longitude,
      );
      return distanceInMeters <= 5000; // 5 KM radius
    }).toList();

    setState(() {}); // UI refresh
  } // This function is end

  // Builds the complete UI of the shop page screen
  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    // final screenH = MediaQuery.of(context).size.height;
    final isLarge = screenW > 600;
    final avatarSize = isLarge ? 64.0 : 48.0;
    final iconSize = isLarge ? 36.0 : 28.0;
    final titleFont = isLarge ? 34.0 : 22.0;

    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: const Color(0xff0F2027),

        title: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: 20,
                ),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  Navigator.pop(context);
                },
              ),
            ),

            // Enhanced Notification Button
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: IconButton(
                    icon: Stack(
                      children: [
                        Icon(
                          Icons.notifications_outlined,
                          color: Colors.white,
                          size: iconSize,
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: const Text(
                              '2',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      // Handle notifications
                    },
                  ),
                ),
                const SizedBox(width: 15),
                // Enhanced Shopping card Button
                // Enhanced Shopping Cart Button - CORRECTED
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: IconButton(
                    icon: Stack(
                      children: [
                        Icon(
                          Icons.shopping_bag,
                          color: Colors.white,
                          size: iconSize,
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              "6",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      // Navigate to MyCartScreen
                      Navigator.push(
                        context,
                        PageRouteBuilder(
                          pageBuilder:
                              (context, animation, secondaryAnimation) =>
                                  const MyCartScreen(),
                          transitionsBuilder:
                              (context, animation, secondaryAnimation, child) {
                                return SlideTransition(
                                  position:
                                      Tween<Offset>(
                                        begin: const Offset(1.0, 0.0),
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
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      // drawer: const ProfileMainScreen(),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Back Arrow Button
                      SizedBox(height: 12),

                      // Enhanced Header with Back Arrow
                      _buildHeader(avatarSize, iconSize, isLarge),
                      const SizedBox(height: 20),

                      // Enhanced Title with Animation
                      _buildAnimatedTitle(titleFont),

                      const SizedBox(height: 20),

                      // Enhanced Search Box
                      _buildSearchBox(isLarge),

                      const SizedBox(height: 24),

                      // Enhanced Carousel with Brands
                      _buildBrandCarousel(),

                      const SizedBox(height: 24),

                      // Enhanced Recommended Section
                      _buildRecommendedSection(isLarge),

                      const SizedBox(height: 16),

                      // Horizontal recommended shops
                      _buildRecommendedShops(screenW, isLarge),

                      const SizedBox(height: 24),

                      // Enhanced Nearby Section
                      _buildNearbySection(isLarge),

                      const SizedBox(height: 16),

                      // Nearby shops
                      _buildNearbyShops(),

                      const SizedBox(height: 24),

                      // Enhanced Featured Section
                      _buildFeaturedSection(isLarge),

                      const SizedBox(height: 16),

                      // Featured shop list
                      _buildFeaturedShops(screenW, isLarge),

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),

      // Enhanced Floating Action Button for Cart
    );
  } // This function is end

  // Builds header section with profile image and location info
  Widget _buildHeader(double avatarSize, double iconSize, bool isLarge) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.15),
            Colors.white.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          // Profile Avatar with Hero Animation
          Hero(
            tag: 'profile-avatar',
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(avatarSize),
                child: Image.network(
                  'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcS-xnGLZJFli6FRyXSlm8-QnpJb9hh30HffEA&s',
                  height: avatarSize,
                  width: avatarSize,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Location with Enhanced Icon
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.location_on, color: Colors.green, size: iconSize),
          ),

          const SizedBox(width: 8),

          // Address Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Address',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: isLarge ? 12 : 10,
                  ),
                ),
                Text(
                  userAddress,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isLarge ? 14 : 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),
        ],
      ),
    );
  } // This function is end

  // Builds clothing advertisement carousel instead of search message
  Widget _buildAnimatedTitle(double titleFont) {
    return TweenAnimationBuilder(
      duration: const Duration(milliseconds: 1200),
      tween: Tween<double>(begin: 0, end: 1),
      builder: (context, double value, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: _createClothingBannerCarousel(), // Show banner carousel
          ),
        );
      },
    );
  }

  // -------------------------
  // CREATE CLOTHING BANNER CAROUSEL
  // -------------------------
  Widget _createClothingBannerCarousel() {
    // Banner data list (image, title, subtitle, color)
    List<Map<String, String>> bannerList = [
      {
        'image':
            'https://images.unsplash.com/photo-1441986300917-64674bd600d8?w=800&h=400&fit=crop',
        'title': 'Summer Collection 2025',
        'subtitle': 'Up to 70% Off on Trendy Shirts',
        'color': '0xFF6366F1',
      },
      {
        'image':
            'https://images.unsplash.com/photo-1434389677669-e08b4cac3105?w=800&h=400&fit=crop',
        'title': 'Premium Hoodies',
        'subtitle': 'Comfort meets Style - Buy 2 Get 1 Free',
        'color': '0xFF10B981',
      },
      {
        'image':
            'https://m.media-amazon.com/images/S/aplus-media-library-service-media/70e1cf49-c4ac-4bd3-8639-adb3b31dd6eb.__CR0,0,970,600_PT0_SX970_V1___.jpg',
        'title': 'Designer T-Shirts',
        'subtitle': 'Limited Edition Amazon Exclusives',
        'color': '0xFFF59E0B',
      },
      {
        'image':
            'https://images.unsplash.com/photo-1576995853123-5a10305d93c0?w=800&h=400&fit=crop',
        'title': 'Jeans & Denim',
        'subtitle': 'Classic Fits Starting at ₹999',
        'color': '0xFFEF4444',
      },
    ];

    // Banner carousel container
    return SizedBox(
      height: 160, // 🔥 Increased banner height (real app size)
      width: MediaQuery.of(context).size.width,
      // margin: const EdgeInsets.symmetric(horizontal: 12),
      child: CarouselSlider.builder(
        itemCount: bannerList.length,
        itemBuilder: (context, index, realIndex) {
          Map<String, String> currentBanner = bannerList[index];

          return GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact(); // Small vibration effect

              // Navigate to product page based on category
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AmazonProductsPage(
                    categoryFilter: _getBannerCategory(index),
                  ),
                ),
              );
            },
            child: _createSingleBanner(currentBanner),
          );
        },
        options: CarouselOptions(
          height: 160, // 🔥 Same height as container
          viewportFraction: 0.9, // Show part of next banner
          autoPlay: true,
          autoPlayInterval: const Duration(seconds: 3),
          autoPlayAnimationDuration: const Duration(milliseconds: 600),
          enableInfiniteScroll: true,
          enlargeCenterPage: true, // Center banner looks bigger
          scrollDirection: Axis.horizontal,
        ),
      ),
    );
  }

  // -------------------------
  // CREATE SINGLE BANNER DESIGN
  // -------------------------
  Widget _createSingleBanner(Map<String, String> bannerData) {
    return Container(
      width: double.infinity,
      // margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Color(int.parse(bannerData['color']!)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Background image
            Positioned.fill(
              child: Image.network(
                bannerData['image']!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Color(
                      int.parse(bannerData['color']!),
                    ).withValues(alpha: 0.3),
                    child: const Icon(
                      Icons.image,
                      size: 40,
                      color: Colors.white,
                    ),
                  );
                },
              ),
            ),

            // Dark overlay for text visibility
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.4),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.5),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            // Text and button
            Positioned(
              left: 14,
              bottom: 14,
              right: 80,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    bannerData['title']!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    bannerData['subtitle']!,
                    style: const TextStyle(fontSize: 13, color: Colors.white),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // "Shop Now" button
            Positioned(
              right: 12,
              bottom: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Shop Now',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------
  // CATEGORY HELPER FUNCTIONS
  // -------------------------
  String _getBannerCategory(int index) {
    switch (index) {
      case 0:
        return 'shirts';
      case 1:
        return 'hoodies';
      case 2:
        return 't-shirts';
      case 3:
        return 'jeans';
      default:
        return 'all';
    }
  }

  // String _getCategoryFromBanner(int index) {
  //   return _getBannerCategory(index);
  // }

  // Builds search input box with clear and filter options
  Widget _buildSearchBox(bool isLarge) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: LinearGradient(
          colors: [Colors.white, Colors.white.withValues(alpha: 0.95)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.8),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(color: Colors.black87, fontSize: 16),
        decoration: InputDecoration(
          hintText: 'Search shops, brands, locations...',
          hintStyle: TextStyle(color: Colors.grey[600], fontSize: 16),
          prefixIcon: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xff4285F4),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.search, color: Colors.white),
          ),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() {});
                  },
                )
              : Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(Icons.tune, color: Colors.grey[600]),
                ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(25),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
        ),
      ),
    );
  } // This function is end

  // Builds horizontal carousel showing popular brand logos
  Widget _buildBrandCarousel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.storefront, color: Colors.white, size: 24),
              const SizedBox(width: 8),
              Text(
                'Popular Brands',
                style: TextStyle(
                  fontSize: 20,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        CarouselSlider(
          items: [
            for (var img in [
              "https://logolook.net/wp-content/uploads/2023/03/HM-Logo-1968-1999.png",
              "https://atd-bloges.s3.us-east-2.amazonaws.com/wp-content/uploads/2022/08/25054918/14-clothing-line-logos.webp",
              "https://inkbotdesign.com/wp-content/uploads/2025/06/zara-logo-design-1024x559.webp",
              "https://logolook.net/wp-content/uploads/2023/03/HM-Logo-1968-1999.png",
              "https://fabrikbrands.com/wp-content/uploads/Clothing-brand-logos-12-1200x750.png",
              "https://assets.turbologo.ru/blog/ru/2021/11/12073500/Burberry-Logo.png",
            ])
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  // Navigate to brand page
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.8),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Container(
                      width: 120,
                      height: 120,
                      padding: const EdgeInsets.all(16),
                      child: Image.network(
                        img,
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                              Icons.image_not_supported,
                              size: 50,
                              color: Colors.grey,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
          options: CarouselOptions(
            height: 140,
            aspectRatio: 1,
            viewportFraction: 0.35,
            initialPage: 0,
            enableInfiniteScroll: true,
            autoPlay: true,
            autoPlayInterval: const Duration(seconds: 3),
            autoPlayAnimationDuration: const Duration(milliseconds: 800),
            enlargeCenterPage: true,
            enlargeFactor: 0.25,
            scrollDirection: Axis.horizontal,
          ),
        ),
      ],
    );
  } // This function is end

  // Builds recommended section header with view all button
  Widget _buildRecommendedSection(bool isLarge) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.recommend, color: Colors.white, size: 24),
              const SizedBox(width: 8),
              Text(
                'Recommended for you',
                style: TextStyle(
                  fontSize: isLarge ? 22 : 18,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          TextButton(
            onPressed: () {
              // View all recommended
            },
            child: Text(
              'View All',
              style: TextStyle(
                color: Colors.blue[300],
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  } // This function is end

  // Builds horizontal scrolling list of recommended shop cards
  Widget _buildRecommendedShops(double screenW, bool isLarge) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filteredShops.isEmpty
            ? [_buildEmptyState()]
            : _filteredShops.map((s) {
                final cardW = isLarge ? screenW * 0.36 : screenW * 0.45;
                final imageH = isLarge ? 180.0 : 140.0;

                return GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.push(
                      context,
                      PageRouteBuilder(
                        pageBuilder: (context, animation, secondaryAnimation) =>
                            ShopproductPage(shop: s),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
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
                    margin: const EdgeInsets.all(8.0),
                    height: imageH + 120,
                    width: cardW,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        colors: [Colors.white, Color(0xFFF8F9FA)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.8),
                          blurRadius: 10,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Shop Image with Add to Cart
                        Stack(
                          children: [
                            Container(
                              margin: const EdgeInsets.all(12),
                              height: imageH,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(
                                  s.image.isNotEmpty
                                      ? s.image
                                      : 'https://via.placeholder.com/180',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    color: Colors.grey[200],
                                    child: const Icon(
                                      Icons.storefront,
                                      size: 50,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Rating Badge
                            Positioned(
                              top: 20,
                              left: 20,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '4.5',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: isLarge ? 12 : 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Shop Details
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.name,
                                style: TextStyle(
                                  fontSize: isLarge ? 18 : 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.city,
                                style: TextStyle(
                                  fontSize: isLarge ? 14 : 12,
                                  color: Colors.grey[600],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    Icons.access_time,
                                    color: Colors.green,
                                    size: isLarge ? 18 : 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    s.time.isNotEmpty ? s.time : '20-25 min',
                                    style: TextStyle(
                                      fontSize: isLarge ? 14 : 12,
                                      color: Colors.green,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'OPEN',
                                      style: TextStyle(
                                        fontSize: isLarge ? 10 : 8,
                                        color: Colors.blue,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                );
              }).toList(),
      ),
    );
  } // This function is end

  // Builds nearby section header with 5 KM radius badge
  Widget _buildNearbySection(bool isLarge) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.near_me, color: Colors.white, size: 24),
              const SizedBox(width: 8),
              Text(
                'Nearby Shops',
                style: TextStyle(
                  fontSize: isLarge ? 22 : 18,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
            ),
            child: Text(
              'Within 5 KM',
              style: TextStyle(
                color: Colors.green,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  } // This function is end

  // Builds horizontal scrolling list of nearby shop cards
  Widget _buildNearbyShops() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: nearbyShops.isEmpty
            ? [_buildEmptyState()]
            : nearbyShops
                  .where((s) {
                    final q = _searchCtrl.text.trim().toLowerCase();
                    if (q.isEmpty) return true;
                    return s.name.toLowerCase().contains(q) ||
                        s.city.toLowerCase().contains(q);
                  })
                  .map((s) {
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ShopproductPage(shop: s),
                          ),
                        );
                      },
                      child: shopcard1(
                        image: s.image.isNotEmpty
                            ? s.image
                            : 'https://via.placeholder.com/180',
                        shopname: s.name,
                        time: s.time.isNotEmpty ? s.time : '20-25 min',
                      ),
                    );
                  })
                  .toList(),
      ),
    );
  } // This function is end

  // Builds featured section header for all branded shops
  Widget _buildFeaturedSection(bool isLarge) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.branding_watermark, color: Colors.amber, size: 24),
          const SizedBox(width: 8),
          Text(
            'All branded Shops',
            style: TextStyle(
              fontSize: isLarge ? 22 : 18,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  } // This function is end

  // Builds vertical list of featured shop cards
  Widget _buildFeaturedShops(double screenW, bool isLarge) {
    return Column(
      children: (_filteredShops.isEmpty ? [] : _filteredShops.take(3).toList())
          .map(
            (s) => GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                Navigator.push(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        ShopproductPage(shop: s),
                    transitionsBuilder:
                        (context, animation, secondaryAnimation, child) {
                          return SlideTransition(
                            position:
                                Tween<Offset>(
                                  begin: const Offset(0.0, 1.0),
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
              child: shopcard2(
                image1: s.image.isNotEmpty
                    ? s.image
                    : 'https://via.placeholder.com/400',
                shopeName: s.name,
                shop: s,
              ),
            ),
          )
          .toList(),
    );
  } // This function is end

  // Shows empty state when no shops are available
  Widget _buildEmptyState() {
    return Container(
      width: 200,
      height: 200,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.store,
            size: 60,
            color: Colors.white.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 16),
          Text(
            'No shops available',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  } // This function is end

  // Shows horizontally brand names for users
  Widget brandType({String? img, String? text}) {
    final screenW = MediaQuery.of(context).size.width;
    final isLarge = screenW > 600;
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        height: isLarge ? 80 : 60,
        width: isLarge ? 180 : 150,
        decoration: BoxDecoration(
          boxShadow: const [
            BoxShadow(
              spreadRadius: 2,
              blurRadius: 10.2,
              color: Color.fromARGB(255, 174, 181, 184),
            ),
          ],
          borderRadius: BorderRadius.circular(16),
          color: const Color.fromARGB(255, 229, 226, 231),
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(60),
                child: Image.network(
                  img ?? '',
                  height: isLarge ? 60 : 50,
                  width: isLarge ? 60 : 50,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  text ?? '',
                  style: TextStyle(fontSize: isLarge ? 20 : 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  } // This function is end

  // Shows nearest shops for user in small cards
  Widget shopcard1({String? image, String? shopname, String? time}) {
    final screenW = MediaQuery.of(context).size.width;
    final isLarge = screenW > 600;
    final cardW = (screenW > 600) ? screenW * 0.36 : screenW * 0.45;
    final imageH = (screenW > 600) ? 180.0 : 140.0;

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        height: imageH + 90,
        width: cardW,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: const Color.fromARGB(255, 236, 233, 233),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: SizedBox(
                height: imageH,
                width: double.infinity,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Image.network(
                    image ?? '',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 10.0),
              child: Text(
                shopname ?? '',
                style: TextStyle(fontSize: isLarge ? 18 : 14),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 10.0),
              child: Row(
                children: [
                  Icon(
                    Icons.timer,
                    color: Colors.green,
                    size: isLarge ? 18 : 16,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    time ?? '',
                    style: TextStyle(fontSize: isLarge ? 14 : 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  } // This function is end

  // Shows featured shops in large detailed cards with ratings and delivery info
  Widget shopcard2({String? image1, String? shopeName, Shop? shop}) {
    final screenW2 = MediaQuery.of(context).size.width;
    final isLarge = screenW2 > 600;
    final cardH = isLarge ? 360.0 : 300.0;
    final imageH = isLarge ? 220.0 : 150.0;

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        height: cardH,
        width: isLarge ? screenW2 * 0.9 : screenW2 * 0.92,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Colors.white, Color(0xFFF8F9FA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.8),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image with Add to Cart button
            Stack(
              children: [
                Container(
                  margin: const EdgeInsets.all(12),
                  height: imageH,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      image1 ?? '',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.storefront, size: 50),
                      ),
                    ),
                  ),
                ),

                // Add to Cart Button
              ],
            ),

            // Shop Details
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      shopeName ?? '',
                      style: TextStyle(
                        fontSize: isLarge ? 20 : 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star, color: Colors.white, size: 14),
                        const SizedBox(width: 4),
                        const Text(
                          '4.1',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.access_time,
                    color: Colors.green,
                    size: isLarge ? 18 : 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '20-25 mins',
                    style: TextStyle(
                      fontSize: isLarge ? 14 : 12,
                      color: Colors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.location_on,
                    color: Colors.blue,
                    size: isLarge ? 18 : 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '1 KM',
                    style: TextStyle(
                      fontSize: isLarge ? 14 : 12,
                      color: Colors.blue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'FREE DELIVERY',
                      style: TextStyle(
                        fontSize: isLarge ? 10 : 8,
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  } // This function is end
} // This class is end
