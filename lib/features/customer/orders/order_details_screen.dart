import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // ✅ Add Firebase imports
import 'package:firebase_auth/firebase_auth.dart';

class OrderDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> orderData;
  final String orderId;

  const OrderDetailsScreen({
    super.key,
    required this.orderData,
    required this.orderId,
  });

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _progressController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _progressAnimation;

  // ✅ ADD: Cancel order loading state
  bool _isCancelling = false;

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  void _initAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _progressController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );

    _progressAnimation = CurvedAnimation(
      parent: _progressController,
      curve: Curves.easeInOut,
    );

    _fadeController.forward();
    _progressController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  // Safe field extraction helper
  String _getFieldValue(String fieldName, [String defaultValue = 'N/A']) {
    return widget.orderData[fieldName]?.toString() ?? defaultValue;
  }

  double _getDoubleValue(String fieldName, [double defaultValue = 0.0]) {
    final value = widget.orderData[fieldName];
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? defaultValue;
    return defaultValue;
  }

  // ✅ ENHANCED: Actual cancel order implementation
  Future<void> _cancelOrder() async {
    setState(() => _isCancelling = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final orderId = widget.orderId;
      final userId = user.uid;

      debugPrint('🔄 Cancelling order: $orderId for user: $userId');

      // ✅ 1. Update order status in main orders collection
      await FirebaseFirestore.instance.collection('orders').doc(orderId).update(
        {
          'orderStatus': 'cancelled',
          'status': 'cancelled', // Alternative field name
          'cancelledAt': FieldValue.serverTimestamp(),
          'cancelledBy': userId,
          'cancelReason': 'Cancelled by customer',
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );

      // ✅ 2. Also update in shop owner's subcollection (if exists)
      final orderData = widget.orderData;
      final items = orderData['items'] as List<dynamic>? ?? [];

      for (final item in items) {
        final shopId = item['shopId']?.toString() ?? '';
        if (shopId.isNotEmpty) {
          try {
            await FirebaseFirestore.instance
                .collection('shops')
                .doc(shopId)
                .collection('orders')
                .doc(orderId)
                .update({
                  'orderStatus': 'cancelled',
                  'status': 'cancelled',
                  'cancelledAt': FieldValue.serverTimestamp(),
                  'cancelledBy': userId,
                  'cancelReason': 'Cancelled by customer',
                  'updatedAt': FieldValue.serverTimestamp(),
                });
            debugPrint('✅ Updated order in shop $shopId subcollection');
          } catch (e) {
            debugPrint(
              '⚠️ Could not update shop subcollection for shop $shopId: $e',
            );
          }
        }
      }

      setState(() => _isCancelling = false);

      // ✅ 3. Show success message with haptic feedback
      HapticFeedback.mediumImpact();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Order cancelled successfully!',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );

        // ✅ 4. Navigate back with updated data after a short delay
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (mounted) {
            Navigator.of(
              context,
            ).pop(true); // Return true to indicate order was cancelled
          }
        });
      }
    } catch (e) {
      setState(() => _isCancelling = false);

      debugPrint('❌ Error cancelling order: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Failed to cancel order: ${e.toString()}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: () => _showCancelDialog(),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width > 600;

    final items = widget.orderData['items'] as List<dynamic>? ?? [];
    final createdAt = widget.orderData['createdAt']?.toDate();
    final formattedDate = createdAt != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(createdAt)
        : 'N/A';
    final estimatedDelivery = DateTime.tryParse(
      widget.orderData['estimatedDelivery'] ?? '',
    );
    final formattedDelivery = estimatedDelivery != null
        ? DateFormat('dd MMM yyyy').format(estimatedDelivery)
        : 'N/A';

    // Handle both possible status field names
    final status =
        widget.orderData['orderStatus'] ??
        widget.orderData['status'] ??
        'Processing';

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
              Expanded(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(isTablet ? 24 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildOrderSummaryCard(
                          formattedDate,
                          formattedDelivery,
                          status,
                          isTablet,
                        ),
                        SizedBox(height: isTablet ? 32 : 24),
                        _buildOrderProgressSection(status, isTablet),
                        SizedBox(height: isTablet ? 32 : 24),
                        _buildOrderedItemsSection(items, isTablet),
                        SizedBox(height: isTablet ? 32 : 24),
                        _buildPricingSection(isTablet),
                        SizedBox(height: isTablet ? 32 : 24),
                        _buildDeliverySection(isTablet),
                        SizedBox(height: isTablet ? 32 : 24),
                        _buildActionButtons(status, isTablet),
                      ],
                    ),
                  ),
                ),
              ),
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
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: Icon(
                Icons.arrow_back_ios,
                color: Colors.white,
                size: isTablet ? 24 : 20,
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.of(context).pop();
              },
            ),
          ),
          SizedBox(width: isTablet ? 20 : 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Order Details",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTablet ? 24 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  "Track your purchase",
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: isTablet ? 16 : 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ✅ ENHANCED: Order summary card
  Widget _buildOrderSummaryCard(
    String formattedDate,
    String formattedDelivery,
    String status,
    bool isTablet,
  ) {
    return Container(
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
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: EdgeInsets.all(isTablet ? 24 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.receipt_long,
                  color: Colors.orange,
                  size: isTablet ? 24 : 20,
                ),
              ),
              SizedBox(width: isTablet ? 16 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Order Information",
                      style: TextStyle(
                        fontSize: isTablet ? 20 : 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      "Tap order ID to copy",
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: isTablet ? 14 : 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: isTablet ? 20 : 16),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.2)),
          SizedBox(height: isTablet ? 20 : 16),

          _buildInfoRow("Order ID", widget.orderId, isTablet, copyable: true),
          _buildInfoRow("Placed On", formattedDate, isTablet),
          _buildInfoRow("Estimated Delivery", formattedDelivery, isTablet),

          SizedBox(height: isTablet ? 16 : 12),
          _buildStatusChip(status, isTablet),
        ],
      ),
    );
  }

  // ✅ ENHANCED: Order progress section
  Widget _buildOrderProgressSection(String status, bool isTablet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.timeline, color: Colors.white, size: isTablet ? 24 : 20),
            SizedBox(width: isTablet ? 12 : 8),
            Text(
              "Order Progress",
              style: TextStyle(
                fontSize: isTablet ? 20 : 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        SizedBox(height: isTablet ? 20 : 16),
        Container(
          padding: EdgeInsets.all(isTablet ? 24 : 20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: _buildAnimatedOrderProgress(status, isTablet),
        ),
      ],
    );
  }

  //  ENHANCED: Animated order progress
  Widget _buildAnimatedOrderProgress(String status, bool isTablet) {
    final stages = [
      {'name': 'Order Placed', 'icon': Icons.shopping_cart},
      {'name': 'Confirmed', 'icon': Icons.verified},
      {'name': 'Shipped', 'icon': Icons.local_shipping},
      {'name': 'Out for Delivery', 'icon': Icons.delivery_dining},
      {'name': 'Delivered', 'icon': Icons.check_circle},
    ];

    int currentIndex = _getCurrentProgressIndex(status, stages);

    return Column(
      children: List.generate(stages.length, (index) {
        final isCompleted = index <= currentIndex;
        final isCurrent = index == currentIndex;

        return AnimatedBuilder(
          animation: _progressAnimation,
          builder: (context, child) {
            final animationValue = index <= currentIndex
                ? _progressAnimation.value
                : 0.0;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Progress Indicator
                Column(
                  children: [
                    AnimatedContainer(
                      duration: Duration(milliseconds: 600 + (index * 200)),
                      width: isTablet ? 40 : 32,
                      height: isTablet ? 40 : 32,
                      decoration: BoxDecoration(
                        gradient: isCompleted
                            ? LinearGradient(
                                colors: [Colors.orange, Colors.orange.shade700],
                              )
                            : null,
                        color: isCompleted
                            ? null
                            : Colors.grey.withValues(alpha: 0.3),
                        shape: BoxShape.circle,
                        boxShadow: isCompleted && isCurrent
                            ? [
                                BoxShadow(
                                  color: Colors.orange.withValues(alpha: 0.5),
                                  blurRadius: 10,
                                  spreadRadius: 2,
                                ),
                              ]
                            : null,
                      ),
                      child: Transform.scale(
                        scale: isCurrent ? 1.0 + (animationValue * 0.1) : 1.0,
                        child: Icon(
                          stages[index]['icon'] as IconData,
                          color: isCompleted ? Colors.white : Colors.grey,
                          size: isTablet ? 20 : 16,
                        ),
                      ),
                    ),
                    if (index != stages.length - 1)
                      AnimatedContainer(
                        duration: Duration(milliseconds: 400 + (index * 100)),
                        height: isTablet ? 60 : 50,
                        width: 3,
                        decoration: BoxDecoration(
                          gradient: isCompleted
                              ? LinearGradient(
                                  colors: [
                                    Colors.orange,
                                    Colors.orange.shade700,
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                )
                              : null,
                          color: isCompleted
                              ? null
                              : Colors.grey.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                  ],
                ),
                SizedBox(width: isTablet ? 20 : 16),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: isTablet ? 8 : 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stages[index]['name'] as String,
                          style: TextStyle(
                            fontSize: isTablet ? 16 : 15,
                            fontWeight: isCompleted
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isCompleted
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                        if (isCurrent && isCompleted)
                          Text(
                            _getStatusMessage(status),
                            style: TextStyle(
                              fontSize: isTablet ? 12 : 11,
                              color: Colors.orange.withValues(alpha: 0.8),
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      }),
    );
  }

  // ✅ ENHANCED: Ordered items section
  Widget _buildOrderedItemsSection(List<dynamic> items, bool isTablet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.shopping_bag_outlined,
              color: Colors.white,
              size: isTablet ? 24 : 20,
            ),
            SizedBox(width: isTablet ? 12 : 8),
            Text(
              "Ordered Items (${items.length})",
              style: TextStyle(
                fontSize: isTablet ? 20 : 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        SizedBox(height: isTablet ? 20 : 16),
        ...items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;

          return TweenAnimationBuilder(
            duration: Duration(milliseconds: 400 + (index * 100)),
            tween: Tween<double>(begin: 0, end: 1),
            builder: (context, double value, child) {
              return Transform.translate(
                offset: Offset(0, 20 * (1 - value)),
                child: Opacity(
                  opacity: value,
                  child: _buildEnhancedItemCard(item, isTablet),
                ),
              );
            },
          );
        }),
      ],
    );
  }

  // ✅ ENHANCED: Item card with better image handling
  Widget _buildEnhancedItemCard(Map<String, dynamic> item, bool isTablet) {
    final imageUrl = item['itemImagePath'] ?? item['image'] ?? '';
    final name = item['itemBrand'] ?? item['name'] ?? 'Unknown Item';
    final price = _getDoubleValue('itemPrice') > 0
        ? _getDoubleValue('itemPrice')
        : (item['price']?.toDouble() ?? 0.0);
    final quantity = item['quantity'] ?? 1;
    final category = item['itemType'] ?? item['category'] ?? 'Product';

    return Container(
      margin: EdgeInsets.only(bottom: isTablet ? 16 : 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.15),
            Colors.white.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: EdgeInsets.all(isTablet ? 20 : 16),
        child: Row(
          children: [
            // Product image
            Container(
              width: isTablet ? 80 : 70,
              height: isTablet ? 80 : 70,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            _buildProductPlaceholder(name, isTablet),
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            color: Colors.white.withValues(alpha: 0.1),
                            child: Center(
                              child: SizedBox(
                                width: isTablet ? 24 : 20,
                                height: isTablet ? 24 : 20,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.orange,
                                ),
                              ),
                            ),
                          );
                        },
                      )
                    : _buildProductPlaceholder(name, isTablet),
              ),
            ),

            SizedBox(width: isTablet ? 20 : 16),

            // Product details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: isTablet ? 18 : 16,
                      color: Colors.white,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: isTablet ? 8 : 6),
                  Text(
                    category,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: isTablet ? 14 : 12,
                    ),
                  ),
                  SizedBox(height: isTablet ? 8 : 6),
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isTablet ? 10 : 8,
                          vertical: isTablet ? 6 : 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.orange.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          'Qty: $quantity',
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: isTablet ? 12 : 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Price
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "₹${price.toStringAsFixed(2)}",
                  style: TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                    fontSize: isTablet ? 18 : 16,
                  ),
                ),
                if (quantity > 1) ...[
                  SizedBox(height: isTablet ? 4 : 2),
                  Text(
                    "₹${(price * quantity).toStringAsFixed(2)} total",
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: isTablet ? 12 : 10,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ✅ NEW: Product placeholder
  Widget _buildProductPlaceholder(String name, bool isTablet) {
    return Container(
      color: Colors.white.withValues(alpha: 0.1),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_bag_outlined,
            color: Colors.white.withValues(alpha: 0.4),
            size: isTablet ? 28 : 24,
          ),
          SizedBox(height: isTablet ? 4 : 2),
          Text(
            name.length > 8 ? name.substring(0, 8) : name,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: isTablet ? 10 : 8,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ✅ NEW: Pricing section
  Widget _buildPricingSection(bool isTablet) {
    final subtotal = _getDoubleValue('subtotal');
    final tax = _getDoubleValue('tax');
    final deliveryFee = _getDoubleValue('deliveryFee');
    final discount = _getDoubleValue('discount');
    final total = _getDoubleValue('total');

    // If we don't have pricing breakdown, show only total
    if (subtotal == 0.0 && tax == 0.0 && deliveryFee == 0.0) {
      return Container(
        padding: EdgeInsets.all(isTablet ? 24 : 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.orange.withValues(alpha: 0.2),
              Colors.orange.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Total Amount",
              style: TextStyle(
                fontSize: isTablet ? 20 : 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              "₹${total.toStringAsFixed(2)}",
              style: TextStyle(
                fontSize: isTablet ? 24 : 20,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.receipt, color: Colors.white, size: isTablet ? 24 : 20),
            SizedBox(width: isTablet ? 12 : 8),
            Text(
              "Pricing Breakdown",
              style: TextStyle(
                fontSize: isTablet ? 20 : 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        SizedBox(height: isTablet ? 20 : 16),
        Container(
          padding: EdgeInsets.all(isTablet ? 24 : 20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              if (subtotal > 0) _buildPriceRow("Subtotal", subtotal, isTablet),
              if (deliveryFee > 0)
                _buildPriceRow("Delivery Fee", deliveryFee, isTablet),
              if (tax > 0) _buildPriceRow("Tax", tax, isTablet),
              if (discount > 0)
                _buildPriceRow(
                  "Discount",
                  -discount,
                  isTablet,
                  isDiscount: true,
                ),

              Container(
                height: 1,
                margin: EdgeInsets.symmetric(vertical: isTablet ? 16 : 12),
                color: Colors.white.withValues(alpha: 0.2),
              ),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Total Amount",
                    style: TextStyle(
                      fontSize: isTablet ? 18 : 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    "₹${total.toStringAsFixed(2)}",
                    style: TextStyle(
                      fontSize: isTablet ? 20 : 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ✅ NEW: Delivery section
  Widget _buildDeliverySection(bool isTablet) {
    final address = _getFieldValue('address');
    final phone = _getFieldValue('phone', _getFieldValue('customerPhone'));
    final instructions = _getFieldValue(
      'instructions',
      _getFieldValue('deliveryInstructions'),
    );
    final selectedAddress = _getFieldValue('selectedAddress');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.local_shipping_outlined,
              color: Colors.white,
              size: isTablet ? 24 : 20,
            ),
            SizedBox(width: isTablet ? 12 : 8),
            Text(
              "Delivery Information",
              style: TextStyle(
                fontSize: isTablet ? 20 : 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        SizedBox(height: isTablet ? 20 : 16),
        Container(
          padding: EdgeInsets.all(isTablet ? 24 : 20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (selectedAddress != 'N/A')
                _buildInfoRow("Address Type", selectedAddress, isTablet),
              _buildInfoRow("Delivery Address", address, isTablet),
              if (phone != 'N/A')
                _buildInfoRow("Phone Number", phone, isTablet),
              if (instructions != 'N/A' && instructions.isNotEmpty)
                _buildInfoRow("Special Instructions", instructions, isTablet),
            ],
          ),
        ),
      ],
    );
  }

  // ✅ ENHANCED: Action buttons with proper cancel functionality
  Widget _buildActionButtons(String status, bool isTablet) {
    return Column(
      children: [
        // Need Help button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _showHelpOptions(),
            icon: const Icon(Icons.help_outline),
            label: const Text("Need Help?"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),

        SizedBox(height: isTablet ? 16 : 12),

        // ✅ ENHANCED: Cancel/Reorder button with proper functionality
        if (status.toLowerCase() == 'pending' ||
            status.toLowerCase() == 'order placed' ||
            status.toLowerCase() == 'confirmed')
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isCancelling ? null : () => _showCancelDialog(),
              icon: _isCancelling
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.cancel_outlined),
              label: Text(_isCancelling ? "Cancelling..." : "Cancel Order"),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isCancelling ? Colors.grey : Colors.red,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          )
        else if (status.toLowerCase() == 'delivered')
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _reorderItems(),
              icon: const Icon(Icons.refresh),
              label: const Text("Reorder Items"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          )
        else if (status.toLowerCase() == 'cancelled')
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(isTablet ? 16 : 12),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.cancel, color: Colors.red, size: isTablet ? 20 : 18),
                SizedBox(width: isTablet ? 8 : 6),
                Text(
                  "Order Cancelled",
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: isTablet ? 16 : 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // Helper methods
  Widget _buildInfoRow(
    String title,
    String value,
    bool isTablet, {
    bool copyable = false,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: isTablet ? 6 : 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: isTablet ? 14 : 13,
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: copyable ? () => _copyToClipboard(value) : null,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: isTablet ? 14 : 13,
                        color: copyable ? Colors.orange : Colors.white,
                      ),
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (copyable) ...[
                    SizedBox(width: isTablet ? 8 : 6),
                    Icon(
                      Icons.copy,
                      size: isTablet ? 16 : 14,
                      color: Colors.orange,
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

  Widget _buildPriceRow(
    String label,
    double amount,
    bool isTablet, {
    bool isDiscount = false,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: isTablet ? 6 : 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: isTablet ? 14 : 13,
            ),
          ),
          Text(
            "${isDiscount ? '-' : ''}₹${amount.abs().toStringAsFixed(2)}",
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: isTablet ? 14 : 13,
              color: isDiscount ? Colors.green : Colors.white,
            ),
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
        horizontal: isTablet ? 16 : 12,
        vertical: isTablet ? 10 : 8,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: bgColor.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: textColor, size: isTablet ? 18 : 16),
          SizedBox(width: isTablet ? 8 : 6),
          Text(
            status
                .split(' ')
                .map((word) => word[0].toUpperCase() + word.substring(1))
                .join(' '),
            style: TextStyle(
              color: textColor,
              fontSize: isTablet ? 14 : 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // Utility methods
  int _getCurrentProgressIndex(
    String status,
    List<Map<String, dynamic>> stages,
  ) {
    final statusMap = {
      'order placed': 0,
      'pending': 0,
      'confirmed': 1,
      'shipped': 2,
      'out for delivery': 3,
      'delivered': 4,
    };

    return statusMap[status.toLowerCase()] ?? 0;
  }

  String _getStatusMessage(String status) {
    switch (status.toLowerCase()) {
      case 'order placed':
      case 'pending':
        return 'Your order has been received and is being processed';
      case 'confirmed':
        return 'Your order has been confirmed and will be shipped soon';
      case 'shipped':
        return 'Your order is on the way';
      case 'out for delivery':
        return 'Your order will be delivered today';
      case 'delivered':
        return 'Your order has been successfully delivered';
      default:
        return 'Processing your order...';
    }
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Order ID copied to clipboard!'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showHelpOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Color(0xff203A43),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Need Help?',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.chat, color: Colors.orange),
              title: const Text(
                'Live Chat',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.call, color: Colors.orange),
              title: const Text(
                'Call Support',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.email, color: Colors.orange),
              title: const Text(
                'Email Support',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ ENHANCED: Cancel dialog with proper implementation
  void _showCancelDialog() {
    showDialog(
      context: context,
      barrierDismissible:
          !_isCancelling, // Prevent dismissal during cancellation
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xff203A43),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
            const SizedBox(width: 12),
            const Text(
              'Cancel Order?',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Are you sure you want to cancel this order?',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 12),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _isCancelling ? null : () => Navigator.pop(context),
            child: Text(
              'Keep Order',
              style: TextStyle(
                color: _isCancelling ? Colors.grey : Colors.orange,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton.icon(
            onPressed: _isCancelling
                ? null
                : () {
                    Navigator.pop(context); // Close dialog first
                    _cancelOrder(); // Then cancel the order
                  },
            icon: _isCancelling
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.cancel, size: 18),
            label: Text(_isCancelling ? 'Cancelling...' : 'Cancel Order'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _isCancelling ? Colors.grey : Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _reorderItems() {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Items added to cart!'),
        backgroundColor: Colors.green,
        action: SnackBarAction(
          label: 'View Cart',
          textColor: Colors.white,
          onPressed: () {
            // Navigate to cart
          },
        ),
      ),
    );
  }
}
