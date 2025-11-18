import 'dart:io';
import 'dart:async';

import 'package:advisor_app/Auth_Services/auth_services.dart';
import 'package:advisor_app/view/1Login&SignUp/Login&SignUp(Store_Owner)/storeowner_sign_in_withemailpass.dart';
import 'package:flutter/material.dart';
import 'package:advisor_app/model/shopmodel.dart';
import 'package:advisor_app/view/StoreOwner/shopkeeperfolder/add_edit_product.dart';
import 'package:advisor_app/view/StoreOwner/shopkeeperfolder/shop_profile.dart';
import 'package:advisor_app/view/StoreOwner/shopkeeperfolder/manage_products.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class StoreOwnerAdminDashboard extends StatefulWidget {
  const StoreOwnerAdminDashboard({super.key});

  @override
  State<StoreOwnerAdminDashboard> createState() =>
      _StoreOwnerAdminDashboardState();
}

class _StoreOwnerAdminDashboardState extends State<StoreOwnerAdminDashboard>
    with TickerProviderStateMixin {
  List<Shopmodel> products = [];
  String shopName = 'Shop Owner';
  String? shopImageUrl;
  String shopLocation = '';
  bool darkMode = false;
  bool searching = false;

  // ✅ Product category counts
  int shirtsCount = 0;
  int jeansCount = 0;
  int tshirtsCount = 0;
  int hoodiesCount = 0;
  int eyewearCount = 0;
  int otherCount = 0;

  // Followers tracking variables
  int followersCount = 0;

  // Stats section collapse/expand functionality
  bool _isStatsExpanded = false;
  late AnimationController _statsAnimationController;
  late Animation<double> _statsAnimation;

  String selectedCategory = 'All';
  final searchCtrl = TextEditingController();
  StreamSubscription<DocumentSnapshot<Object?>>? shopSub;
  final AuthService _authService = AuthService();

  final categories = [
    'All',
    'Jeans',
    'Shirts',
    'T-Shirts',
    'Hoodies',
    'Other Brands',
  ];

  @override
  void initState() {
    super.initState();

    // Initialize animation controller for stats section
    _statsAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _statsAnimation = CurvedAnimation(
      parent: _statsAnimationController,
      curve: Curves.easeInOut,
    );

    fetchProducts();
    listenShopProfile();
  }

  @override
  void dispose() {
    shopSub?.cancel();
    searchCtrl.dispose();
    _statsAnimationController.dispose();
    super.dispose();
  }

  // ✅ Calculate product category counts
  void _calculateCategoryCounts() {
    shirtsCount = products
        .where(
          (p) =>
              p.itemType.toLowerCase().contains('shirt') &&
              !p.itemType.toLowerCase().contains('t-shirt'),
        )
        .length;

    jeansCount = products
        .where((p) => p.itemType.toLowerCase().contains('jeans'))
        .length;

    tshirtsCount = products
        .where(
          (p) =>
              p.itemType.toLowerCase().contains('t-shirt') ||
              p.itemType.toLowerCase().contains('tshirt'),
        )
        .length;

    hoodiesCount = products
        .where(
          (p) =>
              p.itemType.toLowerCase().contains('hoodie') ||
              p.itemType.toLowerCase().contains('sweatshirt'),
        )
        .length;

    eyewearCount = products
        .where(
          (p) =>
              p.itemType.toLowerCase().contains('eyewear') ||
              p.itemType.toLowerCase().contains('glasses'),
        )
        .length;

    otherCount = products
        .where(
          (p) =>
              !p.itemType.toLowerCase().contains('shirt') &&
              !p.itemType.toLowerCase().contains('jeans') &&
              !p.itemType.toLowerCase().contains('t-shirt') &&
              !p.itemType.toLowerCase().contains('hoodie') &&
              !p.itemType.toLowerCase().contains('eyewear'),
        )
        .length;

    debugPrint(
      '📊 Category Counts: Shirts=$shirtsCount, Jeans=$jeansCount, T-Shirts=$tshirtsCount, Hoodies=$hoodiesCount',
    );
  }

  // Toggle stats section expansion
  void _toggleStatsExpansion() {
    setState(() {
      _isStatsExpanded = !_isStatsExpanded;
    });

    if (_isStatsExpanded) {
      _statsAnimationController.forward();
    } else {
      _statsAnimationController.reverse();
    }
  }

  void listenShopProfile() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    shopSub = FirebaseFirestore.instance
        .collection('shops')
        .doc(user.uid)
        .snapshots()
        .listen((snap) {
          final data = snap.data();
          setState(() {
            shopName = (data?['name'] ?? 'Shop Owner').toString();
            shopImageUrl = (data?['image'] ?? '').toString();
            shopLocation = (data?['location'] ?? '').toString();

            // Track followers count
            final followersData = data?['followersCount'];
            if (followersData is int) {
              followersCount = followersData;
            } else if (followersData is double) {
              followersCount = followersData.toInt();
            } else if (followersData is String) {
              followersCount = int.tryParse(followersData) ?? 0;
            } else {
              followersCount = 0;
            }
          });
        });
  }

  Future<void> fetchProducts() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final snap = await FirebaseFirestore.instance
        .collection('shops')
        .doc(user.uid)
        .collection('products')
        .orderBy('createdAt', descending: true)
        .get();

    setState(() {
      products = snap.docs.map((d) {
        final data = d.data();
        return Shopmodel(
          id: d.id,
          itemBrand: data['brand'] ?? data['name'] ?? '',
          itemDescription: data['description'] ?? '',
          itemType: data['category'] ?? '',
          itemPrice: data['price']?.toString() ?? '',
          itemImagePath: data['image'] ?? '',
        );
      }).toList();
    });

    _calculateCategoryCounts(); // ✅ Calculate counts after fetching products
  }

  Future<void> deleteProduct(Shopmodel p) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('shops')
          .doc(user.uid)
          .collection('products')
          .doc(p.id)
          .delete();

      if (p.itemImagePath.contains('firebasestorage.googleapis.com')) {
        await FirebaseStorage.instance.refFromURL(p.itemImagePath).delete();
      }

      setState(() => products.remove(p));
      _calculateCategoryCounts(); // ✅ Recalculate after deletion
    } catch (e) {
      debugPrint('Delete failed: $e');
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2C5364),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Confirm Logout',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: const Text(
          'Are you sure you want to sign out?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await _logout();
    }
  }

  Future<void> _logout() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          const Center(child: CircularProgressIndicator(color: Colors.orange)),
    );

    await _authService.signOut();

    if (!mounted) return;
    Navigator.pop(context);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const StoreOwnerLoginwithEmail()),
    );
  }

  // Helper method to format followers count
  String _formatFollowersCount(int count) {
    if (count < 1000) {
      return count.toString();
    } else if (count < 1000000) {
      double value = count / 1000.0;
      String formatted = value.toStringAsFixed(1);
      if (formatted.endsWith('.0')) {
        formatted = formatted.substring(0, formatted.length - 2);
      }
      return '${formatted}K';
    } else {
      double value = count / 1000000.0;
      String formatted = value.toStringAsFixed(1);
      if (formatted.endsWith('.0')) {
        formatted = formatted.substring(0, formatted.length - 2);
      }
      return '${formatted}M';
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isTablet = screenWidth > 600;
    final textColor = Colors.white;

    return Scaffold(
      backgroundColor: const Color.fromRGBO(15, 32, 39, 1),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F2027),
        iconTheme: IconThemeData(color: Colors.white),
        elevation: 0,
        title: searching
            ? Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: searchCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search products...',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              )
            : Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.orange, width: 2),
                    ),
                    child: CircleAvatar(
                      radius: isTablet ? 24 : 20,
                      backgroundColor: Colors.white.withValues(alpha: 0.1),
                      backgroundImage:
                          shopImageUrl != null && shopImageUrl!.isNotEmpty
                          ? NetworkImage(shopImageUrl!)
                          : const NetworkImage(
                              'https://picsum.photos/seed/shop/200',
                            ),
                    ),
                  ),
                  SizedBox(width: isTablet ? 16 : 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          shopName,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: isTablet ? 18 : 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (shopLocation.isNotEmpty)
                          Text(
                            shopLocation,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
        actions: [
          IconButton(
            icon: Icon(
              searching ? Icons.close : Icons.search,
              color: Colors.orange,
              size: isTablet ? 26 : 24,
            ),
            onPressed: () => setState(() => searching = !searching),
          ),
        ],
      ),
      drawer: buildDrawer(isTablet),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            buildCollapsibleStatsSection(isTablet),
            SizedBox(height: screenHeight > 800 ? 16 : 12),
            buildCategoryBar(isTablet),
            SizedBox(height: screenHeight > 800 ? 16 : 12),
            Expanded(child: buildProductGrid(isTablet)),
          ],
        ),
      ),
    );
  }

  // ✅ MODIFIED: Stats section now shows Products, Followers + Category Containers
  Widget buildCollapsibleStatsSection(bool isTablet) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isTablet ? 24 : 16,
        vertical: isTablet ? 16 : 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header with toggle button
          GestureDetector(
            onTap: _toggleStatsExpansion,
            child: Container(
              padding: EdgeInsets.all(isTablet ? 20 : 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.analytics,
                      color: Colors.orange,
                      size: isTablet ? 26 : 22,
                    ),
                  ),
                  SizedBox(width: isTablet ? 16 : 12),

                  // ✅ MODIFIED: Mini stats showing category previews
                  if (!_isStatsExpanded) ...[
                    _buildMiniCategoryStat(
                      '👔',
                      '$shirtsCount',
                      Colors.white,
                      isTablet,
                    ),
                    const SizedBox(width: 6),
                    _buildMiniCategoryStat(
                      '👕',
                      '$tshirtsCount',
                      Colors.white,
                      isTablet,
                    ),
                    const SizedBox(width: 6),
                    _buildMiniCategoryStat(
                      '👖',
                      '$jeansCount',
                      Colors.white,
                      isTablet,
                    ),
                    const SizedBox(width: 6),
                    _buildMiniCategoryStat(
                      '🧥',
                      '$hoodiesCount',
                      Colors.white,
                      isTablet,
                    ),
                    SizedBox(width: isTablet ? 16 : 12),
                  ],

                  AnimatedRotation(
                    turns: _isStatsExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 300),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.white,
                        size: isTablet ? 30 : 26,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ✅ MODIFIED: Expandable content with Products, Followers + Categories
          AnimatedBuilder(
            animation: _statsAnimation,
            builder: (context, child) {
              return ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: _statsAnimation.value,
                  child: child,
                ),
              );
            },
            child: Padding(
              padding: EdgeInsets.only(
                left: isTablet ? 20 : 16,
                right: isTablet ? 20 : 16,
                bottom: isTablet ? 20 : 16,
              ),
              child: Column(
                children: [
                  SizedBox(height: isTablet ? 16 : 12),

                  // First Row: Products & Followers
                  Row(
                    children: [
                      Expanded(
                        child: _AnimatedStatCard(
                          title: 'Products',
                          value: '${products.length}',
                          color: Colors.white,
                          icon: Icons.inventory,
                          isTablet: isTablet,
                        ),
                      ),
                      SizedBox(width: isTablet ? 16 : 10),
                      Expanded(
                        child: _AnimatedStatCard(
                          title: 'Followers',
                          value: _formatFollowersCount(followersCount),
                          color: Colors.white,
                          icon: Icons.people,
                          isTablet: isTablet,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isTablet ? 16 : 12),

                  // ✅ CATEGORY CONTAINERS: Shirts & T-Shirts
                  Row(
                    children: [
                      Expanded(
                        child: _CategoryStatCard(
                          title: 'Shirts',
                          emoji: '👔',
                          value: '$shirtsCount',
                          color: Colors.white,
                          isTablet: isTablet,
                        ),
                      ),
                      SizedBox(width: isTablet ? 16 : 10),
                      Expanded(
                        child: _CategoryStatCard(
                          title: 'T-Shirts',
                          emoji: '👕',
                          value: '$tshirtsCount',
                          color: Colors.white,
                          isTablet: isTablet,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isTablet ? 16 : 12),

                  // ✅ CATEGORY CONTAINERS: Jeans & Hoodies
                  Row(
                    children: [
                      Expanded(
                        child: _CategoryStatCard(
                          title: 'Jeans',
                          emoji: '👖',
                          value: '$jeansCount',
                          color: Colors.white,
                          isTablet: isTablet,
                        ),
                      ),
                      SizedBox(width: isTablet ? 16 : 10),
                      Expanded(
                        child: _CategoryStatCard(
                          title: 'Hoodies',
                          emoji: '🧥',
                          value: '$hoodiesCount',
                          color: Colors.white,
                          isTablet: isTablet,
                        ),
                      ),
                    ],
                  ),

                  // ✅ Additional categories if available
                  if (eyewearCount > 0 || otherCount > 0) ...[
                    SizedBox(height: isTablet ? 16 : 12),
                    Row(
                      children: [
                        if (eyewearCount > 0)
                          Expanded(
                            child: _CategoryStatCard(
                              title: 'Eyewear',
                              emoji: '🕶️',
                              value: '$eyewearCount',
                              color: Colors.teal,
                              isTablet: isTablet,
                            ),
                          ),
                        if (eyewearCount > 0 && otherCount > 0)
                          SizedBox(width: isTablet ? 16 : 10),
                        if (otherCount > 0)
                          Expanded(
                            child: _CategoryStatCard(
                              title: 'Others',
                              emoji: '📦',
                              value: '$otherCount',
                              color: Colors.grey,
                              isTablet: isTablet,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ✅ NEW: Mini category stat for collapsed view
  Widget _buildMiniCategoryStat(
    String emoji,
    String value,
    Color color,
    bool isTablet,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 8 : 6,
        vertical: isTablet ? 4 : 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: TextStyle(fontSize: isTablet ? 12 : 10)),
          SizedBox(width: isTablet ? 4 : 2),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: isTablet ? 12 : 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCategoryBar(bool isTablet) {
    return SizedBox(
      height: isTablet ? 60 : 50,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: isTablet ? 24 : 16),
        child: Row(
          children: categories.map((c) {
            final isSel = selectedCategory == c;
            return Container(
              margin: EdgeInsets.only(right: isTablet ? 12 : 8),
              child: FilterChip(
                label: Text(
                  c,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: isTablet ? 14 : 12,
                  ),
                ),
                selected: isSel,
                onSelected: (_) => setState(() => selectedCategory = c),
                selectedColor: Colors.orange,
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                side: BorderSide(
                  color: isSel
                      ? Colors.orange
                      : Colors.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget buildProductGrid(bool isTablet) {
    final filtered = products.where((p) {
      if (selectedCategory != 'All' && p.itemType != selectedCategory) {
        return false;
      }
      final q = searchCtrl.text.toLowerCase();
      return p.itemBrand.toLowerCase().contains(q) ||
          p.itemDescription.toLowerCase().contains(q);
    }).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: isTablet ? 100 : 80,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            SizedBox(height: isTablet ? 24 : 16),
            Text(
              'No products found',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: isTablet ? 20 : 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: isTablet ? 12 : 8),
            Text(
              'Add some products to see them here',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: isTablet ? 16 : 14,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: EdgeInsets.all(isTablet ? 24 : 16),
      itemCount: filtered.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isTablet ? 3 : 2,
        mainAxisSpacing: isTablet ? 20 : 16,
        crossAxisSpacing: isTablet ? 20 : 16,
        childAspectRatio: 0.75,
      ),
      itemBuilder: (_, i) {
        final p = filtered[i];
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: p.itemImagePath.startsWith('http')
                            ? Image.network(
                                p.itemImagePath,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                errorBuilder: (_, _, _) => Container(
                                  color: Colors.grey[200],
                                  child: Icon(
                                    Icons.image_not_supported,
                                    color: Colors.grey[400],
                                    size: isTablet ? 50 : 40,
                                  ),
                                ),
                              )
                            : Image.file(
                                File(p.itemImagePath),
                                fit: BoxFit.cover,
                                width: double.infinity,
                                errorBuilder: (_, _, _) => Container(
                                  color: Colors.grey[200],
                                  child: Icon(
                                    Icons.image_not_supported,
                                    color: Colors.grey[400],
                                    size: isTablet ? 50 : 40,
                                  ),
                                ),
                              ),
                      ),
                      Positioned(
                        top: isTablet ? 12 : 8,
                        right: isTablet ? 12 : 8,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            vertical: isTablet ? 6 : 4,
                            horizontal: isTablet ? 10 : 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Rs.${p.itemPrice}',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: isTablet ? 14 : 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(isTablet ? 12 : 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.itemBrand,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: isTablet ? 16 : 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: isTablet ? 6 : 4),
                    Text(
                      p.itemDescription,
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: isTablet ? 14 : 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Enhanced drawer (keeping existing drawer code)
  Drawer buildDrawer(bool isTablet) {
    return Drawer(
      width: isTablet ? 320 : null,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF141E30), Color(0xFF243B55)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF141E30), Color(0xFF243B55)],
                ),
              ),
              accountName: Text(
                shopName,
                style: TextStyle(
                  fontSize: isTablet ? 18 : 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              accountEmail: Text(
                shopLocation.isNotEmpty ? shopLocation : 'Shop Owner',
                style: TextStyle(fontSize: isTablet ? 14 : 12),
              ),
              currentAccountPicture: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.orange, width: 2),
                ),
                child: CircleAvatar(
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  backgroundImage:
                      shopImageUrl != null && shopImageUrl!.isNotEmpty
                      ? NetworkImage(shopImageUrl!)
                      : const NetworkImage(
                          'https://picsum.photos/seed/shop/200',
                        ),
                ),
              ),
            ),

            // Followers information in drawer
            Container(
              margin: EdgeInsets.all(isTablet ? 20 : 16),
              padding: EdgeInsets.all(isTablet ? 20 : 16),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.purple.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.purple.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.people,
                      color: Colors.purple,
                      size: isTablet ? 26 : 24,
                    ),
                  ),
                  SizedBox(width: isTablet ? 16 : 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatFollowersCount(followersCount),
                          style: TextStyle(
                            fontSize: isTablet ? 22 : 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.purple,
                          ),
                        ),
                        Text(
                          'Total Followers',
                          style: TextStyle(
                            fontSize: isTablet ? 14 : 12,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            drawerTile(Icons.inventory_2, 'Manage Products', isTablet, () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ManageProducts(
                    products: products,
                    onDelete: (id) {
                      setState(() => products.removeWhere((p) => p.id == id));
                    },
                    onUpdate: (updated) {
                      setState(() {
                        final idx = products.indexWhere(
                          (p) => p.id == updated.id,
                        );
                        if (idx != -1) {
                          products[idx] = updated;
                        } else {
                          products.insert(0, updated);
                        }
                      });
                    },
                  ),
                ),
              );
            }),

            drawerTile(Icons.store, 'Add Product', isTablet, () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => AddEditProductFirebase()),
              );
            }),

            drawerTile(Icons.store, 'Shop Profile', isTablet, () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ShopProfile()),
              );
            }),

            const Spacer(),

            ListTile(
              leading: Icon(
                Icons.logout,
                color: Colors.white,
                size: isTablet ? 26 : 24,
              ),
              title: Text(
                'Sign out',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isTablet ? 16 : 14,
                ),
              ),
              onTap: _confirmLogout,
            ),

            SizedBox(height: isTablet ? 20 : 16),
          ],
        ),
      ),
    );
  }
}

// Enhanced drawer tile with screen awareness
ListTile drawerTile(
  IconData icon,
  String title,
  bool isTablet,
  VoidCallback onTap,
) => ListTile(
  leading: Icon(icon, color: Colors.white, size: isTablet ? 26 : 24),
  title: Text(
    title,
    style: TextStyle(color: Colors.white, fontSize: isTablet ? 16 : 14),
  ),
  onTap: onTap,
  contentPadding: EdgeInsets.symmetric(
    horizontal: isTablet ? 24 : 16,
    vertical: isTablet ? 8 : 4,
  ),
);

// Enhanced stat card with screen awareness
class _AnimatedStatCard extends StatelessWidget {
  final String title, value;
  final Color color;
  final IconData icon;
  final bool isTablet;

  const _AnimatedStatCard({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
    required this.isTablet,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: isTablet ? 90 : 80,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      padding: EdgeInsets.all(isTablet ? 16 : 12),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(isTablet ? 10 : 8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: isTablet ? 26 : 22),
          ),
          SizedBox(width: isTablet ? 14 : 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: isTablet ? 15 : 13,
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: isTablet ? 4 : 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: isTablet ? 20 : 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ✅ NEW: Category stat card with emoji
class _CategoryStatCard extends StatelessWidget {
  final String title, value, emoji;
  final Color color;
  final bool isTablet;

  const _CategoryStatCard({
    required this.title,
    required this.value,
    required this.emoji,
    required this.color,
    required this.isTablet,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: isTablet ? 85 : 75,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      padding: EdgeInsets.all(isTablet ? 14 : 10),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(isTablet ? 10 : 8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(emoji, style: TextStyle(fontSize: isTablet ? 24 : 20)),
          ),
          SizedBox(width: isTablet ? 12 : 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: isTablet ? 14 : 12,
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: isTablet ? 4 : 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: isTablet ? 20 : 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
