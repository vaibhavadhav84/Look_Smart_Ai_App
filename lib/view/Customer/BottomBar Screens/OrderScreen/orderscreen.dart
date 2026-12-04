import 'package:advisor_app/view/Customer/BottomBar%20Screens/OrderScreen/orderdeatailscreen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen>
    with TickerProviderStateMixin {
  String _selectedFilter = 'All';
  String _searchQuery = '';
  bool _isSearching = false;

  late AnimationController _animationController;
  late AnimationController _refreshController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _refreshAnimation;

  final TextEditingController _searchController = TextEditingController();
  final List<String> _statusFilters = [
    'All',
    'Pending',
    'Confirmed',
    'Shipped',
    'Out for Delivery',
    'Delivered',
    'Cancelled',
  ];

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  void _initAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _refreshController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0.0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
        );

    _refreshAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _refreshController, curve: Curves.easeInOut),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _refreshController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width > 600;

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
              _buildEnhancedAppBar(isTablet),
              _buildOrdersSummary(isTablet),
              _buildSearchAndFilter(isTablet),
              Expanded(child: _buildOrdersList(isTablet)),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ ENHANCED: Professional app bar
  Widget _buildEnhancedAppBar(bool isTablet) {
    return Container(
      padding: EdgeInsets.all(isTablet ? 24 : 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.black.withValues(alpha: 0.3), Colors.transparent],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
            ),
            child: Icon(
              Icons.receipt_long,
              color: Colors.orange,
              size: isTablet ? 28 : 24,
            ),
          ),
          SizedBox(width: isTablet ? 20 : 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isSearching ? "Search Orders" : "My Orders",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTablet ? 26 : 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _isSearching
                      ? "Find your orders quickly"
                      : "Track your purchases & deliveries",
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: isTablet ? 16 : 14,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: Icon(
                    _isSearching ? Icons.close : Icons.search,
                    color: Colors.orange,
                    size: isTablet ? 28 : 24,
                  ),
                  onPressed: () {
                    setState(() {
                      _isSearching = !_isSearching;
                      if (!_isSearching) {
                        _searchController.clear();
                        _searchQuery = '';
                      }
                    });
                    HapticFeedback.lightImpact();
                  },
                ),
              ),
              SizedBox(width: isTablet ? 12 : 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: RotationTransition(
                  turns: _refreshAnimation,
                  child: IconButton(
                    icon: Icon(
                      Icons.refresh,
                      color: Colors.white,
                      size: isTablet ? 28 : 24,
                    ),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      _refreshController.forward().then((_) {
                        _refreshController.reset();
                      });
                      setState(() {});
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ✅ NEW: Orders summary stats
  Widget _buildOrdersSummary(bool isTablet) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('userId', isEqualTo: currentUser.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();

        final orders = snapshot.data!.docs;
        final totalOrders = orders.length;
        final deliveredOrders = orders.where((o) {
          final data = o.data() as Map<String, dynamic>;
          final status = (data['orderStatus'] ?? data['status'] ?? '')
              .toString()
              .toLowerCase();
          return status.contains('delivered');
        }).length;

        final totalSpent = orders.fold<double>(0.0, (totalSum, order) {
          final data = order.data() as Map<String, dynamic>;
          final total = (data['total'] ?? data['pricing']?['total'] ?? 0)
              .toDouble();
          return totalSum + total;
        });

        return Container(
          margin: EdgeInsets.symmetric(horizontal: isTablet ? 24 : 20),
          padding: EdgeInsets.all(isTablet ? 20 : 16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  "Total Orders",
                  totalOrders.toString(),
                  Icons.shopping_bag_outlined,
                  Colors.blue,
                  isTablet,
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
                  deliveredOrders.toString(),
                  Icons.check_circle,
                  Colors.green,
                  isTablet,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              Expanded(
                child: _buildStatItem(
                  "Total Spent",
                  "₹${totalSpent.toStringAsFixed(0)}",
                  Icons.currency_rupee,
                  Colors.orange,
                  isTablet,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
    bool isTablet,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: isTablet ? 24 : 20),
        SizedBox(height: isTablet ? 8 : 6),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: isTablet ? 18 : 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: isTablet ? 12 : 10,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildSearchAndFilter(bool isTablet) {
    return Container(
      padding: EdgeInsets.all(isTablet ? 24 : 20),
      child: Column(
        children: [
          // Search bar (when searching)
          if (_isSearching)
            Container(
              margin: EdgeInsets.only(bottom: isTablet ? 16 : 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              child: TextField(
                controller: _searchController,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isTablet ? 16 : 14,
                ),
                decoration: InputDecoration(
                  hintText: 'Search by order ID or product name...',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: isTablet ? 20 : 16,
                    vertical: isTablet ? 16 : 12,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: Colors.white.withValues(alpha: 0.6),
                    size: isTablet ? 24 : 20,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear,
                            color: Colors.white.withValues(alpha: 0.6),
                            size: isTablet ? 20 : 18,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
                onChanged: (value) {
                  setState(() => _searchQuery = value.toLowerCase());
                },
              ),
            ),

          // Filter chips
          SizedBox(
            height: isTablet ? 60 : 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _statusFilters.length,
              itemBuilder: (context, index) {
                final filter = _statusFilters[index];
                final isSelected = _selectedFilter == filter;
                return Container(
                  margin: EdgeInsets.only(right: isTablet ? 12 : 8),
                  child: FilterChip(
                    label: Text(
                      filter,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.orange,
                        fontSize: isTablet ? 14 : 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() => _selectedFilter = filter);
                      HapticFeedback.selectionClick();
                    },
                    backgroundColor: Colors.transparent,
                    selectedColor: Colors.orange,
                    side: BorderSide(
                      color: isSelected
                          ? Colors.orange
                          : Colors.orange.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList(bool isTablet) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return _buildEmptyState(
        'Please login to view your orders',
        Icons.login,
        isTablet,
        showLoginButton: true,
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('userId', isEqualTo: currentUser.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingState(isTablet);
        }

        if (snapshot.hasError) {
          return _buildErrorState(snapshot.error.toString(), isTablet);
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(
            "You haven't placed any orders yet!",
            Icons.shopping_bag_outlined,
            isTablet,
          );
        }

        final orders = snapshot.data!.docs;

        // Client-side sorting by createdAt
        orders.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;

          final aCreatedAt = aData['createdAt'] as Timestamp?;
          final bCreatedAt = bData['createdAt'] as Timestamp?;

          if (aCreatedAt == null && bCreatedAt == null) return 0;
          if (aCreatedAt == null) return 1;
          if (bCreatedAt == null) return -1;

          return bCreatedAt.compareTo(aCreatedAt); // Newest first
        });

        final filteredOrders = _filterOrders(orders);

        if (filteredOrders.isEmpty) {
          return _buildEmptyState(
            _searchQuery.isNotEmpty
                ? "No orders found for '$_searchQuery'"
                : "No ${_selectedFilter.toLowerCase()} orders found",
            _searchQuery.isNotEmpty ? Icons.search_off : Icons.filter_list_off,
            isTablet,
          );
        }

        return FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: RefreshIndicator(
              color: Colors.orange,
              onRefresh: () async {
                setState(() {});
                await Future.delayed(const Duration(milliseconds: 500));
              },
              child: ListView.builder(
                padding: EdgeInsets.all(isTablet ? 24 : 20),
                itemCount: filteredOrders.length,
                itemBuilder: (context, index) {
                  final order = filteredOrders[index];
                  final data = order.data() as Map<String, dynamic>;

                  return TweenAnimationBuilder(
                    duration: Duration(milliseconds: 400 + (index * 50)),
                    tween: Tween<double>(begin: 0, end: 1),
                    builder: (context, double value, child) {
                      return Transform.translate(
                        offset: Offset(0, 20 * (1 - value)),
                        child: Opacity(
                          opacity: value,
                          child: _buildEnhancedOrderCard(order, data, isTablet),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  List<QueryDocumentSnapshot> _filterOrders(
    List<QueryDocumentSnapshot> orders,
  ) {
    return orders.where((order) {
      final data = order.data() as Map<String, dynamic>;
      final items = data['items'] as List<dynamic>? ?? [];
      final status = (data['orderStatus'] ?? data['status'] ?? 'pending')
          .toString()
          .toLowerCase();

      // Filter by status
      bool statusMatch =
          _selectedFilter == 'All' ||
          status.contains(_selectedFilter.toLowerCase()) ||
          (_selectedFilter == 'Pending' &&
              (status == 'pending' || status == 'order placed'));

      // Filter by search query
      bool searchMatch = _searchQuery.isEmpty;
      if (_searchQuery.isNotEmpty) {
        final orderId = order.id.toLowerCase();
        final itemNames = items
            .map(
              (item) => (item['itemBrand'] ?? item['name'] ?? '')
                  .toString()
                  .toLowerCase(),
            )
            .join(' ');

        searchMatch =
            orderId.contains(_searchQuery) || itemNames.contains(_searchQuery);
      }

      return statusMatch && searchMatch;
    }).toList();
  }

  // ✅ ENHANCED: Order card with product images
  Widget _buildEnhancedOrderCard(
    QueryDocumentSnapshot order,
    Map<String, dynamic> data,
    bool isTablet,
  ) {
    final List<dynamic> items = data['items'] ?? [];
    final status = (data['orderStatus'] ?? data['status'] ?? 'pending')
        .toString();
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
    final estimatedDelivery = DateTime.tryParse(
      data['estimatedDelivery'] ?? '',
    );
    final total = (data['total'] ?? data['pricing']?['total'] ?? 0).toDouble();

    final formattedDate = createdAt != null
        ? DateFormat('MMM dd, yyyy • hh:mm a').format(createdAt)
        : 'N/A';
    final formattedDelivery = estimatedDelivery != null
        ? DateFormat('MMM dd, yyyy').format(estimatedDelivery)
        : 'N/A';

    return Container(
      margin: EdgeInsets.only(bottom: isTablet ? 24 : 20),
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
            Navigator.push(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) =>
                    OrderDetailsScreen(orderData: data, orderId: order.id),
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
          child: Column(
            children: [
              // Header with order info
              Container(
                padding: EdgeInsets.all(isTablet ? 20 : 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order #${order.id.length > 12 ? '${order.id.substring(0, 12)}...' : order.id}',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: isTablet ? 18 : 16,
                              ),
                            ),
                            SizedBox(height: isTablet ? 6 : 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time,
                                  color: Colors.white.withValues(alpha: 0.6),
                                  size: isTablet ? 16 : 14,
                                ),
                                SizedBox(width: isTablet ? 6 : 4),
                                Text(
                                  formattedDate,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: isTablet ? 14 : 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _buildStatusChip(status, isTablet),
                            SizedBox(height: isTablet ? 8 : 6),
                            Text(
                              '₹${total.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.bold,
                                fontSize: isTablet ? 20 : 18,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    SizedBox(height: isTablet ? 16 : 12),

                    // ✅ ENHANCED: Product images row
                    if (items.isNotEmpty) ...[
                      SizedBox(
                        height: isTablet ? 80 : 70,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: items.length > 4 ? 4 : items.length,
                          itemBuilder: (context, index) {
                            if (index == 3 && items.length > 4) {
                              // Show +more indicator
                              return Container(
                                width: isTablet ? 80 : 70,
                                margin: EdgeInsets.only(
                                  right: isTablet ? 12 : 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.more_horiz,
                                      color: Colors.white.withValues(
                                        alpha: 0.8,
                                      ),
                                      size: isTablet ? 24 : 20,
                                    ),
                                    SizedBox(height: isTablet ? 4 : 2),
                                    Text(
                                      '+${items.length - 3}',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.8,
                                        ),
                                        fontWeight: FontWeight.bold,
                                        fontSize: isTablet ? 14 : 12,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            final item = items[index];
                            final imageUrl =
                                item['itemImagePath'] ?? item['image'] ?? '';

                            return Container(
                              width: isTablet ? 80 : 70,
                              margin: EdgeInsets.only(right: isTablet ? 12 : 8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: imageUrl.isNotEmpty
                                    ? Image.network(
                                        imageUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            _buildProductPlaceholder(
                                              item,
                                              isTablet,
                                            ),
                                        loadingBuilder:
                                            (context, child, loadingProgress) {
                                              if (loadingProgress == null) {
                                                return child;
                                              }
                                              return Container(
                                                color: Colors.white.withValues(
                                                  alpha: 0.1,
                                                ),
                                                child: Center(
                                                  child: SizedBox(
                                                    width: isTablet ? 24 : 20,
                                                    height: isTablet ? 24 : 20,
                                                    child:
                                                        const CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: Colors.orange,
                                                        ),
                                                  ),
                                                ),
                                              );
                                            },
                                      )
                                    : _buildProductPlaceholder(item, isTablet),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Items summary
              if (items.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isTablet ? 20 : 16,
                    vertical: isTablet ? 16 : 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        color: Colors.white.withValues(alpha: 0.6),
                        size: isTablet ? 18 : 16,
                      ),
                      SizedBox(width: isTablet ? 8 : 6),
                      Text(
                        '${items.length} item${items.length > 1 ? 's' : ''} • ${items.map((i) => i['itemBrand'] ?? i['name'] ?? 'Product').take(2).join(', ')}${items.length > 2 ? '...' : ''}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: isTablet ? 14 : 13,
                        ),
                      ),
                    ],
                  ),
                ),

              // Footer with delivery info
              Container(
                padding: EdgeInsets.all(isTablet ? 20 : 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (estimatedDelivery != null) ...[
                      Row(
                        children: [
                          Icon(
                            Icons.local_shipping_outlined,
                            size: isTablet ? 18 : 16,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                          SizedBox(width: isTablet ? 8 : 6),
                          Text(
                            "Delivery: $formattedDelivery",
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: isTablet ? 14 : 12,
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: isTablet ? 18 : 16,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                          SizedBox(width: isTablet ? 8 : 6),
                          Text(
                            "Processing order...",
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: isTablet ? 14 : 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                    Row(
                      children: [
                        Text(
                          "View Details",
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: isTablet ? 14 : 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: isTablet ? 6 : 4),
                        Icon(
                          Icons.arrow_forward_ios,
                          color: Colors.orange,
                          size: isTablet ? 16 : 14,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ NEW: Product placeholder
  Widget _buildProductPlaceholder(Map<String, dynamic> item, bool isTablet) {
    return Container(
      color: Colors.white.withValues(alpha: 0.1),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_bag_outlined,
            color: Colors.white.withValues(alpha: 0.4),
            size: isTablet ? 24 : 20,
          ),
          SizedBox(height: isTablet ? 4 : 2),
          Text(
            (item['itemBrand'] ?? item['name'] ?? 'Item').toString().substring(
              0,
              (item['itemBrand'] ?? item['name'] ?? 'Item').toString().length >
                      6
                  ? 6
                  : (item['itemBrand'] ?? item['name'] ?? 'Item')
                        .toString()
                        .length,
            ),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: isTablet ? 10 : 8,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status, bool isTablet) {
    Color bgColor;
    Color textColor;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'delivered':
        bgColor = Colors.green;
        textColor = Colors.white;
        icon = Icons.check_circle;
        break;
      case 'shipped':
      case 'out for delivery':
        bgColor = Colors.blue;
        textColor = Colors.white;
        icon = Icons.local_shipping;
        break;
      case 'cancelled':
        bgColor = Colors.red;
        textColor = Colors.white;
        icon = Icons.cancel;
        break;
      case 'confirmed':
        bgColor = Colors.orange;
        textColor = Colors.white;
        icon = Icons.verified;
        break;
      default:
        bgColor = Colors.grey;
        textColor = Colors.white;
        icon = Icons.hourglass_bottom;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 12 : 10,
        vertical: isTablet ? 8 : 6,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: bgColor.withValues(alpha: 0.3),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: textColor, size: isTablet ? 14 : 12),
          SizedBox(width: isTablet ? 6 : 4),
          Text(
            status
                .split(' ')
                .map((word) => word[0].toUpperCase() + word.substring(1))
                .join(' '),
            style: TextStyle(
              color: textColor,
              fontSize: isTablet ? 11 : 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState(bool isTablet) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Colors.orange, strokeWidth: 3),
          SizedBox(height: isTablet ? 24 : 20),
          Text(
            'Loading your orders...',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: isTablet ? 18 : 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error, bool isTablet) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(isTablet ? 24 : 20),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
            ),
            child: Icon(
              Icons.error_outline,
              size: isTablet ? 60 : 50,
              color: Colors.red.withValues(alpha: 0.8),
            ),
          ),
          SizedBox(height: isTablet ? 24 : 20),
          Text(
            'Something went wrong!',
            style: TextStyle(
              color: Colors.white,
              fontSize: isTablet ? 20 : 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: isTablet ? 12 : 8),
          Container(
            margin: EdgeInsets.symmetric(horizontal: isTablet ? 40 : 20),
            padding: EdgeInsets.all(isTablet ? 16 : 12),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
            ),
            child: Text(
              error,
              style: TextStyle(
                color: Colors.red.withValues(alpha: 0.8),
                fontSize: isTablet ? 14 : 12,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(height: isTablet ? 24 : 20),
          ElevatedButton.icon(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: isTablet ? 24 : 20,
                vertical: isTablet ? 12 : 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
    String message,
    IconData icon,
    bool isTablet, {
    bool showLoginButton = false,
  }) {
    return Center(
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(isTablet ? 40 : 32),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 2,
                ),
              ),
              child: Icon(
                icon,
                size: isTablet ? 80 : 64,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
            SizedBox(height: isTablet ? 32 : 24),
            Text(
              message,
              style: TextStyle(
                fontSize: isTablet ? 22 : 20,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: isTablet ? 16 : 12),
            Text(
              showLoginButton
                  ? 'Sign in to track your purchases'
                  : 'Start shopping to see your orders here',
              style: TextStyle(
                fontSize: isTablet ? 16 : 14,
                color: Colors.white.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
            if (showLoginButton)
              Padding(
                padding: EdgeInsets.only(top: isTablet ? 32 : 24),
                child: ElevatedButton.icon(
                  onPressed: () {
                    // Navigate to login screen
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/login',
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.login),
                  label: const Text('Login Now'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: isTablet ? 32 : 24,
                      vertical: isTablet ? 16 : 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
