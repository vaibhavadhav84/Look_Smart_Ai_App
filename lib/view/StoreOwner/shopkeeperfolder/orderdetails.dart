import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';

class ShopOrderHistoryPage extends StatefulWidget {
  const ShopOrderHistoryPage({super.key});

  @override
  State<ShopOrderHistoryPage> createState() => _ShopOrderHistoryPageState();
}

class _ShopOrderHistoryPageState extends State<ShopOrderHistoryPage>
    with TickerProviderStateMixin {
  String searchQuery = '';
  String statusFilter = 'All';
  bool sortDescending = true;
  bool isLoading = true;
  List<Map<String, dynamic>> orders = [];
  String debugInfo = '';

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadOrdersWithTypeCheck();
  }

  void _initAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );

    _fadeController.forward();
  }

  // ✅ FIXED: Smart image URL extraction
  String _getImageUrl(Map<String, dynamic> item) {
    final possibleFields = [
      'itemImagePath',
      'imageUrl',
      'image',
      'productImage',
      'itemImage',
      'imagePath',
      'thumbnail',
    ];

    for (String field in possibleFields) {
      final url = item[field];
      if (url != null && url.toString().trim().isNotEmpty) {
        final urlStr = url.toString().trim();
        if (urlStr.startsWith('http://') || urlStr.startsWith('https://')) {
          debugPrint(
            '✅ Found valid image URL in field "$field": ${urlStr.substring(0, 50)}...',
          );
          return urlStr;
        }
      }
    }

    debugPrint(
      '❌ No valid image URL found for item: ${item['itemBrand'] ?? 'Unknown'}',
    );
    debugPrint('Available fields: ${item.keys.toList()}');
    return '';
  }

  // Safe number conversion
  double _safeToDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      try {
        return double.parse(value.replaceAll(',', ''));
      } catch (e) {
        debugPrint('⚠️ Failed to parse "$value" as double: $e');
        return 0.0;
      }
    }
    return 0.0;
  }

  // ✅ ENHANCED: Load orders with complete customer information
  Future<void> _loadOrdersWithTypeCheck() async {
    setState(() {
      isLoading = true;
      debugInfo = 'Loading...';
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          isLoading = false;
          debugInfo = '❌ User not authenticated';
        });
        return;
      }

      final currentUserId = user.uid;
      debugPrint('🔍 Current User ID (Shop Owner): $currentUserId');

      List<Map<String, dynamic>> allOrders = [];

      // Get all products belonging to current shop owner
      Set<String> myProductIds = {};
      try {
        final shopsSnapshot = await FirebaseFirestore.instance
            .collection('shops')
            .where('ownerId', isEqualTo: currentUserId)
            .get();

        for (var shopDoc in shopsSnapshot.docs) {
          myProductIds.add(shopDoc.id);

          try {
            final shopProductsSnapshot = await FirebaseFirestore.instance
                .collection('shops')
                .doc(shopDoc.id)
                .collection('products')
                .get();

            for (var productDoc in shopProductsSnapshot.docs) {
              myProductIds.add(productDoc.id);
            }
          } catch (e) {
            debugPrint('⚠️ No products subcollection in shop ${shopDoc.id}');
          }
        }

        try {
          final userProductsSnapshot = await FirebaseFirestore.instance
              .collection('products')
              .where('ownerId', isEqualTo: currentUserId)
              .get();

          for (var doc in userProductsSnapshot.docs) {
            myProductIds.add(doc.id);
          }
        } catch (e) {
          debugPrint('⚠️ No global products collection or field');
        }

        debugPrint('📦 Total unique products found: ${myProductIds.length}');
        debugPrint('📦 My Product IDs: $myProductIds');
      } catch (e) {
        debugPrint('❌ Error finding products: $e');
      }

      // ✅ ENHANCED: Get orders with complete customer information
      try {
        final allOrdersSnapshot = await FirebaseFirestore.instance
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .get();

        debugPrint('📋 Scanning ${allOrdersSnapshot.docs.length} orders...');

        for (var doc in allOrdersSnapshot.docs) {
          final data = doc.data();
          final items = data['items'] as List<dynamic>? ?? [];

          bool hasMyProducts = false;
          List<Map<String, dynamic>> myOrderItems = [];
          double myTotal = 0.0;

          for (var item in items) {
            try {
              final productId = item['productId']?.toString() ?? '';
              final shopId = item['shopId']?.toString() ?? '';

              if (myProductIds.contains(productId) ||
                  myProductIds.contains(shopId) ||
                  shopId == currentUserId ||
                  productId == currentUserId) {
                hasMyProducts = true;

                final priceValue = item['itemPrice'] ?? item['price'] ?? 0;
                final price = _safeToDouble(priceValue);
                final quantity = (item['quantity'] ?? 1) as int;
                final itemTotal = price * quantity;

                myTotal += itemTotal;

                // ✅ ENHANCED: Create safe item with proper image URL
                final safeItem = Map<String, dynamic>.from(item);
                safeItem['safePrice'] = price;
                safeItem['safeTotal'] = itemTotal;
                safeItem['safeImageUrl'] = _getImageUrl(item);
                myOrderItems.add(safeItem);

                debugPrint(
                  '✅ Found my item: ${item['itemBrand'] ?? 'Unknown'} - ₹$price × $quantity = ₹$itemTotal',
                );
              }
            } catch (e) {
              debugPrint('⚠️ Error processing item: $e');
            }
          }

          if (hasMyProducts && myOrderItems.isNotEmpty) {
            final safeOrderData = Map<String, dynamic>.from(data);
            safeOrderData['docId'] = doc.id;
            safeOrderData['myItems'] = myOrderItems;
            safeOrderData['myTotal'] = myTotal;
            safeOrderData['totalItems'] = items.length;
            safeOrderData['myItemsCount'] = myOrderItems.length;

            // ✅ ENHANCED: Ensure customer information is available
            safeOrderData['customerName'] =
                data['customerName'] ?? 'Unknown Customer';
            safeOrderData['customerEmail'] =
                data['customerEmail'] ?? 'Not provided';
            safeOrderData['customerPhone'] =
                data['customerPhone'] ?? data['phone'] ?? 'Not provided';
            safeOrderData['address'] =
                data['address'] ?? 'Address not provided';
            safeOrderData['paymentMethod'] = data['paymentMethod'] ?? 'Unknown';
            safeOrderData['paymentStatus'] = data['paymentStatus'] ?? 'Unknown';

            allOrders.add(safeOrderData);
          }
        }
      } catch (e, stackTrace) {
        debugPrint('❌ Error scanning orders: $e');
        debugPrint('Stack trace: $stackTrace');
      }

      setState(() {
        orders = allOrders;
        isLoading = false;
        debugInfo =
            '''
📊 Orders Summary:
• Shop Owner: ${currentUserId.substring(0, 8)}...
• My Products: ${myProductIds.length}
• Orders Found: ${allOrders.length}
• Total Revenue: ₹${allOrders.fold(0.0, (totalSum, order) => totalSum + (order['myTotal'] ?? 0.0)).toStringAsFixed(2)}
        ''';
      });

      debugPrint('Final orders loaded: ${allOrders.length}');
    } catch (e) {
      debugPrint(' Error loading orders: $e');
      setState(() {
        isLoading = false;
        debugInfo = ' Error: $e';
      });
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildEnhancedAppBar(),
              if (debugInfo.isNotEmpty) _buildStatsCard(),
              _buildFilterBar(),
              Expanded(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: isLoading
                      ? _buildLoadingState()
                      : orders.isEmpty
                      ? _buildEmptyState()
                      : _buildOrdersList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  //  ENHANCED: Professional app bar
  Widget _buildEnhancedAppBar() {
    final totalRevenue = orders.fold(
      0.0,
      (totalSum, order) => totalSum + (order['myTotal'] ?? 0.0),
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.black.withValues(alpha: 0.3), Colors.transparent],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: Colors.orange.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  color: Colors.orange,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Order Management",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "${orders.length} orders • ₹${totalRevenue.toStringAsFixed(2)} revenue",
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ENHANCED: Stats card
  Widget _buildStatsCard() {
    final pendingOrders = orders
        .where(
          (o) =>
              (o['orderStatus'] ?? o['status'] ?? '').toLowerCase() ==
              'pending',
        )
        .length;
    final confirmedOrders = orders
        .where(
          (o) =>
              (o['orderStatus'] ?? o['status'] ?? '').toLowerCase() ==
              'confirmed',
        )
        .length;
    final deliveredOrders = orders
        .where(
          (o) =>
              (o['orderStatus'] ?? o['status'] ?? '').toLowerCase() ==
              'delivered',
        )
        .length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildStatItem(
              "Pending",
              pendingOrders,
              Colors.orange,
              Icons.hourglass_empty,
            ),
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.white.withValues(alpha: 0.2),
          ),
          Expanded(
            child: _buildStatItem(
              "Confirmed",
              confirmedOrders,
              Colors.white,
              Icons.check_circle_outline,
            ),
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.white.withValues(alpha: 0.2),
          ),
          Expanded(
            child: _buildStatItem(
              "Delivered",
              deliveredOrders,
              Colors.green,
              Icons.check_circle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, int count, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          count.toString(),
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  // ✅ ENHANCED: Filter bar
  Widget _buildFilterBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: TextField(
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "Search orders...",
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onChanged: (value) =>
                    setState(() => searchQuery = value.toLowerCase()),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.filter_list, color: Colors.white),
              onSelected: (value) => setState(() => statusFilter = value),
              color: const Color(0xff203A43),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              itemBuilder: (context) => [
                _buildFilterMenuItem('All', 'All Orders', Icons.list_alt),
                _buildFilterMenuItem(
                  'pending',
                  'Pending',
                  Icons.hourglass_empty,
                ),
                _buildFilterMenuItem(
                  'confirmed',
                  'Confirmed',
                  Icons.check_circle_outline,
                ),
                _buildFilterMenuItem(
                  'delivered',
                  'Delivered',
                  Icons.check_circle,
                ),
                _buildFilterMenuItem('cancelled', 'Cancelled', Icons.cancel),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _buildFilterMenuItem(
    String value,
    String label,
    IconData icon,
  ) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 18),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }

  //  ENHANCED: Loading state
  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Colors.orange, strokeWidth: 3),
          SizedBox(height: 20),
          Text(
            'Loading your orders...',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
        ],
      ),
    );
  }

  // ENHANCED: Orders list with filtering
  Widget _buildOrdersList() {
    List<Map<String, dynamic>> filteredOrders = orders.where((order) {
      final matchesSearch =
          searchQuery.isEmpty ||
          (order['orderId']?.toString().toLowerCase().contains(searchQuery) ==
              true) ||
          (order['customerName']?.toString().toLowerCase().contains(
                searchQuery,
              ) ==
              true);

      final orderStatus = (order['orderStatus'] ?? order['status'] ?? '')
          .toString()
          .toLowerCase();
      final matchesFilter =
          statusFilter == 'All' || orderStatus == statusFilter.toLowerCase();

      return matchesSearch && matchesFilter;
    }).toList();

    if (filteredOrders.isEmpty && searchQuery.isNotEmpty) {
      return _buildNoResultsState();
    }

    return RefreshIndicator(
      onRefresh: _loadOrdersWithTypeCheck,
      color: Colors.orange,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: filteredOrders.length,
        itemBuilder: (context, index) {
          return TweenAnimationBuilder(
            duration: Duration(milliseconds: 300 + (index * 100)),
            tween: Tween<double>(begin: 0, end: 1),
            builder: (context, double value, child) {
              return Transform.translate(
                offset: Offset(0, 30 * (1 - value)),
                child: Opacity(
                  opacity: value,
                  child: _buildEnhancedOrderCard(filteredOrders[index], index),
                ),
              );
            },
          );
        },
      ),
    );
  }

  //  ENHANCED: Order card with COMPLETE customer information display
  Widget _buildEnhancedOrderCard(Map<String, dynamic> data, int index) {
    final orderId = data["orderId"] ?? data["docId"] ?? "Unknown";
    final customerName = data["customerName"] ?? "Unknown Customer";
    final customerPhone = data["customerPhone"] ?? data["phone"] ?? "";
    // final customerEmail = data["customerEmail"] ?? "";

    final myTotal = data["myTotal"]?.toDouble() ?? 0.0;
    final total = myTotal > 0
        ? myTotal
        : _safeToDouble(data["total"] ?? data["shopTotal"]);

    final status = data["orderStatus"] ?? data["status"] ?? "pending";
    final myItemsCount = data["myItemsCount"] ?? 0;
    final paymentMethod = data["paymentMethod"] ?? "Unknown";
    final createdAt = data["createdAt"];
    final myItems = data['myItems'] as List<dynamic>? ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.15),
            Colors.white.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            HapticFeedback.lightImpact();
            _showEnhancedOrderDetails(data);
          },
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ✅ ENHANCED: Order header with complete customer info
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Order #${orderId.toString().length > 12 ? '${orderId.toString().substring(0, 12)}...' : orderId}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),

                          // ✅ ENHANCED: Customer name with avatar
                          Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: Colors.blue.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.blue.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Icon(
                                  Icons.person,
                                  color: Colors.blue,
                                  size: 14,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  customerName,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),

                          // ✅ ENHANCED: Customer phone with clickable call button
                          if (customerPhone.isNotEmpty &&
                              customerPhone != 'Not provided') ...[
                            const SizedBox(height: 4),
                            GestureDetector(
                              onTap: () => _makePhoneCall(customerPhone),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withValues(
                                        alpha: 0.2,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Icon(
                                      Icons.phone,
                                      color: Colors.green,
                                      size: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      customerPhone,
                                      style: TextStyle(
                                        color: Colors.green.withValues(
                                          alpha: 0.9,
                                        ),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Icon(
                                    Icons.call,
                                    color: Colors.green.withValues(alpha: 0.7),
                                    size: 12,
                                  ),
                                ],
                              ),
                            ),
                          ],

                          // ✅ ENHANCED: Payment method with COD highlighting
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: paymentMethod.toLowerCase() == 'cod'
                                      ? Colors.orange.withValues(alpha: 0.2)
                                      : Colors.purple.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: paymentMethod.toLowerCase() == 'cod'
                                        ? Colors.orange.withValues(alpha: 0.4)
                                        : Colors.purple.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      paymentMethod.toLowerCase() == 'cod'
                                          ? Icons.payments
                                          : Icons.credit_card,
                                      color:
                                          paymentMethod.toLowerCase() == 'cod'
                                          ? Colors.orange
                                          : Colors.purple,
                                      size: 12,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      paymentMethod.toUpperCase(),
                                      style: TextStyle(
                                        color:
                                            paymentMethod.toLowerCase() == 'cod'
                                            ? Colors.orange
                                            : Colors.purple,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Status chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusColor(status).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _getStatusColor(status).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getStatusIcon(status),
                            color: _getStatusColor(status),
                            size: 12,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              color: _getStatusColor(status),
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ✅ FIXED: Product images row with proper image loading
                if (myItems.isNotEmpty) ...[
                  SizedBox(
                    height: 60,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: myItems.length > 4 ? 4 : myItems.length,
                      itemBuilder: (context, index) {
                        if (index == 3 && myItems.length > 4) {
                          return Container(
                            width: 60,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                '+${myItems.length - 3}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        }

                        final item = myItems[index];
                        final imageUrl = item['safeImageUrl']?.toString() ?? '';

                        return Container(
                          width: 60,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: imageUrl.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: imageUrl,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Container(
                                      color: Colors.white.withValues(
                                        alpha: 0.1,
                                      ),
                                      child: const Center(
                                        child: SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.orange,
                                          ),
                                        ),
                                      ),
                                    ),
                                    errorWidget: (context, url, error) {
                                      debugPrint(
                                        '❌ Failed to load image: $url, Error: $error',
                                      );
                                      return _buildImagePlaceholder(item);
                                    },
                                  )
                                : _buildImagePlaceholder(item),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Order info
                Row(
                  children: [
                    Icon(
                      Icons.shopping_bag_outlined,
                      color: Colors.white.withValues(alpha: 0.6),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$myItemsCount items',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 13,
                      ),
                    ),
                    const Spacer(),
                    if (createdAt != null) ...[
                      Icon(
                        Icons.access_time,
                        color: Colors.white.withValues(alpha: 0.6),
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatDate(createdAt),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 12),

                // Total amount
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xff4285F4).withValues(alpha: 0.2),
                            const Color(0xff4285F4).withValues(alpha: 0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xff4285F4).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.currency_rupee,
                            color: Color(0xff4285F4),
                            size: 16,
                          ),
                          Text(
                            total.toStringAsFixed(2),
                            style: const TextStyle(
                              color: Color(0xff4285F4),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white.withValues(alpha: 0.4),
                      size: 16,
                    ),
                  ],
                ),

                // Action buttons
                if (status.toLowerCase() == 'pending') ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              _updateOrderStatus(data['docId'], 'confirmed'),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Accept'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              _updateOrderStatus(data['docId'], 'cancelled'),
                          icon: const Icon(Icons.close, size: 16),
                          label: const Text('Reject'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                if (status.toLowerCase() == 'confirmed') ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          _updateOrderStatus(data['docId'], 'delivered'),
                      icon: const Icon(Icons.local_shipping, size: 16),
                      label: const Text('Mark as Delivered'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ✅ ENHANCED: Better image placeholder
  Widget _buildImagePlaceholder(Map<String, dynamic> item) {
    final itemName = item['itemBrand'] ?? item['name'] ?? 'Item';
    final itemType = item['itemType'] ?? item['category'] ?? '';

    return Container(
      color: Colors.white.withValues(alpha: 0.1),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _getItemIcon(itemType),
            color: Colors.white.withValues(alpha: 0.4),
            size: 20,
          ),
          const SizedBox(height: 2),
          Text(
            itemName.toString().length > 6
                ? itemName.toString().substring(0, 6)
                : itemName.toString(),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 8,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ✅ NEW: Get appropriate icon based on item type
  IconData _getItemIcon(String itemType) {
    switch (itemType.toLowerCase()) {
      case 'shirt':
      case 'shirts':
        return Icons.checkroom;
      case 't-shirt':
      case 'tshirt':
        return Icons.dry_cleaning;
      case 'hoodie':
      case 'hoodies':
      case 'sweatshirt':
        return Icons.checkroom_outlined;
      case 'shoes':
      case 'footwear':
        return Icons.style;
      case 'accessories':
        return Icons.watch;
      default:
        return Icons.shopping_bag_outlined;
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
                width: 2,
              ),
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No orders yet',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Orders will appear here when customers\nbuy your products',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadOrdersWithTypeCheck,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh Orders'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: Colors.white.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 16),
          const Text(
            'No matching orders',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your search or filters',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          TextButton.icon(
            onPressed: () {
              setState(() {
                searchQuery = '';
                statusFilter = 'All';
              });
            },
            icon: const Icon(Icons.clear, color: Colors.orange),
            label: const Text(
              'Clear filters',
              style: TextStyle(color: Colors.orange),
            ),
          ),
        ],
      ),
    );
  }

  // Helper methods
  Future<void> _updateOrderStatus(String orderId, String newStatus) async {
    try {
      await FirebaseFirestore.instance.collection('orders').doc(orderId).update(
        {'orderStatus': newStatus, 'updatedAt': FieldValue.serverTimestamp()},
      );

      _loadOrdersWithTypeCheck();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  newStatus == 'confirmed'
                      ? Icons.check_circle
                      : newStatus == 'delivered'
                      ? Icons.local_shipping
                      : Icons.info,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Text('Order $newStatus successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text('Error: $e')),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  // ✅ NEW: Phone call functionality
  void _makePhoneCall(String phoneNumber) async {
    if (phoneNumber.isNotEmpty && phoneNumber != 'Not provided') {
      final Uri phoneUri = Uri(scheme: 'tel', path: phoneNumber);
      try {
        if (await canLaunchUrl(phoneUri)) {
          await launchUrl(phoneUri);
        } else {
          throw 'Could not launch $phoneUri';
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not make phone call: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Phone number not available'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  // ✅ ENHANCED: Order details modal with complete customer info
  void _showEnhancedOrderDetails(Map<String, dynamic> orderData) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff203A43), Color(0xff2C5364)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.receipt_long,
                            color: Colors.orange,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Order Details',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Order #${orderData["orderId"] ?? "Unknown"}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // ✅ ENHANCED: Customer information card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.blue.withValues(alpha: 0.1),
                            Colors.blue.withValues(alpha: 0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.blue.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.person,
                                  color: Colors.blue,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Customer Information',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          _buildDetailRow(
                            'Name',
                            orderData['customerName'] ?? 'Unknown',
                          ),
                          _buildDetailRow(
                            'Phone',
                            orderData['customerPhone'] ??
                                orderData['phone'] ??
                                'Not provided',
                          ),
                          _buildDetailRow(
                            'Email',
                            orderData['customerEmail'] ?? 'Not provided',
                          ),
                          _buildDetailRow(
                            'Address',
                            orderData['address'] ?? 'Not provided',
                          ),
                          _buildDetailRow(
                            'Payment Method',
                            orderData['paymentMethod'] ?? 'Unknown',
                          ),
                          _buildDetailRow(
                            'Payment Status',
                            orderData['paymentStatus'] ?? 'Unknown',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Items with FIXED images
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.shopping_bag_outlined,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Ordered Items (${orderData["myItemsCount"] ?? 0})',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          ...((orderData['myItems'] as List?)?.map(
                                (item) => Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.1,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      // ✅ FIXED: Product image in details modal
                                      Container(
                                        width: 60,
                                        height: 60,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withValues(
                                              alpha: 0.2,
                                            ),
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child:
                                              (item['safeImageUrl']
                                                          ?.toString() ??
                                                      '')
                                                  .isNotEmpty
                                              ? CachedNetworkImage(
                                                  imageUrl:
                                                      item['safeImageUrl'],
                                                  fit: BoxFit.cover,
                                                  placeholder: (context, url) =>
                                                      Container(
                                                        color: Colors.white
                                                            .withValues(
                                                              alpha: 0.1,
                                                            ),
                                                        child: const Center(
                                                          child: SizedBox(
                                                            width: 20,
                                                            height: 20,
                                                            child:
                                                                CircularProgressIndicator(
                                                                  strokeWidth:
                                                                      2,
                                                                  color: Colors
                                                                      .orange,
                                                                ),
                                                          ),
                                                        ),
                                                      ),
                                                  errorWidget:
                                                      (context, url, error) =>
                                                          _buildImagePlaceholder(
                                                            item,
                                                          ),
                                                )
                                              : _buildImagePlaceholder(item),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item['itemBrand'] ??
                                                  'Unknown Item',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              item['itemType'] ?? 'Product',
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.7,
                                                ),
                                                fontSize: 12,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Qty: ${item['quantity']} × ₹${_safeToDouble(item['itemPrice'] ?? item['price']).toStringAsFixed(2)}',
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.8,
                                                ),
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '₹${item['safeTotal']?.toStringAsFixed(2) ?? '0.00'}',
                                        style: const TextStyle(
                                          color: Color(0xff4285F4),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ) ??
                              []),

                          const SizedBox(height: 16),
                          Container(
                            height: 1,
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          const SizedBox(height: 16),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total Amount:',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '₹${(orderData['myTotal'] ?? 0.0).toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Color(0xff4285F4),
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Close button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Close',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    try {
      if (timestamp is Timestamp) {
        final date = timestamp.toDate();
        return DateFormat('MMM dd, yyyy').format(date);
      }
      return "";
    } catch (_) {
      return "";
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'delivered':
        return Colors.green;
      case 'confirmed':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      case 'pending':
        return Colors.orange;
      default:
        return Colors.white;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'delivered':
        return Icons.check_circle;
      case 'confirmed':
        return Icons.check_circle_outline;
      case 'cancelled':
        return Icons.cancel;
      case 'pending':
        return Icons.hourglass_empty;
      default:
        return Icons.help_outline;
    }
  }
}
