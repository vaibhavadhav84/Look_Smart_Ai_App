// import 'package:advisor_app/model/carditem_model.dart';
// import 'package:advisor_app/view/StoreOwner/userHomefile/cardcheckout.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';

// class MyCartScreen extends StatefulWidget {
//   final List<CartItem>? initialItems;

//   const MyCartScreen({super.key, this.initialItems});

//   @override
//   State<MyCartScreen> createState() => _MyCartScreenState();
// }

// class _MyCartScreenState extends State<MyCartScreen>
//     with TickerProviderStateMixin {
//   final FirebaseAuth _auth = FirebaseAuth.instance;
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;

//   List<CartItem> cartItems = [];
//   TextEditingController discountController = TextEditingController();
//   bool _isLoading = true;
//   bool _isProcessingCheckout = false;

//   late AnimationController _animationController;
//   late Animation<double> _fadeAnimation;
//   late Animation<Offset> _slideAnimation;

//   double subtotal = 0.0;
//   double discount = 11.00;
//   double deliveryFee = 50.0;
//   double tax = 0.0; // Will be calculated as 18% GST
//   double total = 0.0;

//   @override
//   void initState() {
//     super.initState();
//     _initAnimations();
//     _loadCartItemsFromFirebase();
//     _initAnimations();
//     _loadCartItemsFromFirebase();

//     // Cleanup invalid items after a short delay
//     Future.delayed(Duration(seconds: 2), () {
//       _cleanupInvalidItems();
//     });
//   }

//   void _initAnimations() {
//     _animationController = AnimationController(
//       duration: const Duration(milliseconds: 800),
//       vsync: this,
//     );

//     _fadeAnimation = CurvedAnimation(
//       parent: _animationController,
//       curve: Curves.easeInOut,
//     );

//     _slideAnimation =
//         Tween<Offset>(begin: const Offset(0.0, 0.3), end: Offset.zero).animate(
//           CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
//         );

//     _animationController.forward();
//   }

//   @override
//   void dispose() {
//     _animationController.dispose();
//     discountController.dispose();
//     super.dispose();
//   }

//   Future<void> _loadCartItemsFromFirebase() async {
//     setState(() => _isLoading = true);

//     try {
//       final uid = _auth.currentUser?.uid;
//       if (uid == null) {
//         debugPrint(' User not authenticated');
//         setState(() => _isLoading = false);
//         return;
//       }

//       debugPrint(' Loading cart for user: $uid');

//       // Listen to real-time cart updates
//       _firestore.collection('carts').doc(uid).collection('items').snapshots().listen((
//         snapshot,
//       ) {
//         debugPrint(
//           'Firebase snapshot received: ${snapshot.docs.length} documents',
//         );

//         List<CartItem> loadedItems = [];
//         Set<String> addedProductIds = <String>{}; // Track added products

//         for (var doc in snapshot.docs) {
//           final data = doc.data();
//           debugPrint('Processing document: ${doc.id} with data: $data');

//           // मराठीत समजावणी: Multiple field names check करतो
//           final productName =
//               data['itemBrand'] ??
//               data['name'] ??
//               data['productName'] ??
//               data['title'] ??
//               '';

//           // मराठीत समजावणी: Price parsing
//           double productPrice = 0.0;
//           if (data['itemPrice'] != null) {
//             if (data['itemPrice'] is String) {
//               String priceStr = data['itemPrice']
//                   .toString()
//                   .replaceAll('₹', '')
//                   .replaceAll(',', '');
//               productPrice = double.tryParse(priceStr) ?? 0.0;
//             } else {
//               productPrice =
//                   double.tryParse(data['itemPrice'].toString()) ?? 0.0;
//             }
//           } else if (data['price'] != null) {
//             productPrice = double.tryParse(data['price'].toString()) ?? 0.0;
//           }

//           debugPrint(' Product: $productName, Price: $productPrice');

//           // मराठीत समजावणी: Skip empty/invalid products
//           if (productName.trim().isEmpty || productPrice <= 0) {
//             debugPrint(
//               ' Skipping invalid product: name="$productName", price=$productPrice',
//             );
//             continue;
//           }

//           // मराठीत समजावणी: Check for duplicates using productId
//           final productId = data['productId'] ?? doc.id;
//           if (addedProductIds.contains(productId)) {
//             debugPrint(' Skipping duplicate product: $productId');
//             continue;
//           }

//           // Create cart item
//           final cartItem = CartItem(
//             id: doc.id,
//             name: productName,
//             category: data['itemType'] ?? data['category'] ?? 'Fashion',
//             price: productPrice,
//             quantity: (data['quantity'] as int?) ?? 1,
//             imageUrl: data['itemImagePath'] ?? data['imageUrl'] ?? '',
//             productId: productId,
//           );

//           loadedItems.add(cartItem);
//           addedProductIds.add(productId); // Mark as added
//           debugPrint(' Added cart item: ${cartItem.name} - ₹${cartItem.price}');
//         }

//         // मराठीत समजावणी: Handle initial items - only if cart is empty from Firebase
//         if (widget.initialItems != null && loadedItems.isEmpty) {
//           debugPrint(
//             ' Processing ${widget.initialItems!.length} initial items',
//           );

//           for (var item in widget.initialItems!) {
//             debugPrint(' Checking initial item: ${item.name} - ₹${item.price}');

//             // Skip if already processed or invalid
//             if (addedProductIds.contains(item.productId) ||
//                 item.name.trim().isEmpty ||
//                 item.price <= 0) {
//               debugPrint(' Skipping initial item: ${item.name}');
//               continue;
//             }

//             loadedItems.add(item);
//             addedProductIds.add(item.productId);
//             debugPrint(' Added initial item: ${item.name}');

//             // Add to Firebase asynchronously
//             _addItemToFirebase(item);
//           }
//         }

//         debugPrint(' Final cart items count: ${loadedItems.length}');

//         setState(() {
//           cartItems = loadedItems;
//           _isLoading = false;
//         });

//         _calculateTotals();
//       });
//     } catch (e) {
//       debugPrint(' Error loading cart items: $e');
//       setState(() => _isLoading = false);

//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Error loading cart: $e'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     }
//   }

//   // Method to clean up any empty/invalid items from Firebase
//   Future<void> _cleanupInvalidItems() async {
//     try {
//       final uid = _auth.currentUser?.uid;
//       if (uid == null) return;

//       final snapshot = await _firestore
//           .collection('carts')
//           .doc(uid)
//           .collection('items')
//           .get();

//       for (var doc in snapshot.docs) {
//         final data = doc.data();
//         final name = data['itemBrand'] ?? data['name'] ?? '';
//         final price =
//             double.tryParse(data['itemPrice']?.toString() ?? '0') ?? 0.0;

//         // Delete invalid items
//         if (name.trim().isEmpty || price <= 0) {
//           debugPrint(' Deleting invalid item: ${doc.id}');
//           await doc.reference.delete();
//         }
//       }
//     } catch (e) {
//       debugPrint(' Error cleaning up invalid items: $e');
//     }
//   }

//   // Call this in initState after loading items

//   Future<void> _addItemToFirebase(CartItem item) async {
//     try {
//       final uid = _auth.currentUser?.uid;
//       if (uid == null) {
//         debugPrint(' Cannot add to Firebase: User not authenticated');
//         return;
//       }

//       // मराठीत समजावणी: Strict validation
//       if (item.name.trim().isEmpty || item.price <= 0) {
//         debugPrint(
//           ' Cannot add invalid item to Firebase: name="${item.name}", price=${item.price}',
//         );
//         return;
//       }

//       // मराठीत समजावणी: Check if item already exists in Firebase
//       final existingDoc = await _firestore
//           .collection('carts')
//           .doc(uid)
//           .collection('items')
//           .doc(item.id)
//           .get();

//       if (existingDoc.exists) {
//         debugPrint(' Item already exists in Firebase: ${item.name}');
//         return; // Don't add duplicate
//       }

//       debugPrint(' Adding item to Firebase: ${item.name} - ₹${item.price}');

//       await _firestore
//           .collection('carts')
//           .doc(uid)
//           .collection('items')
//           .doc(item.id)
//           .set({
//             'productId': item.productId,
//             'itemBrand': item.name,
//             'itemType': item.category,
//             'itemPrice': item.price.toString(),
//             'quantity': item.quantity,
//             'itemImagePath': item.imageUrl,
//             'imageUrl': item.imageUrl, // Backup field
//             'addedAt': FieldValue.serverTimestamp(),
//           });

//       debugPrint(' Successfully added item to Firebase');
//     } catch (e) {
//       debugPrint(' Error adding item to Firebase: $e');
//     }
//   }

//   // Update quantity in Firebase
//   Future<void> _updateQuantityInFirebase(String itemId, int newQuantity) async {
//     try {
//       final uid = _auth.currentUser?.uid;
//       if (uid == null) return;

//       await _firestore
//           .collection('carts')
//           .doc(uid)
//           .collection('items')
//           .doc(itemId)
//           .update({'quantity': newQuantity});
//     } catch (e) {
//       debugPrint('Error updating quantity: $e');
//     }
//   }

//   // Remove item from Firebase
//   Future<void> _removeItemFromFirebase(String itemId) async {
//     try {
//       final uid = _auth.currentUser?.uid;
//       if (uid == null) return;

//       await _firestore
//           .collection('carts')
//           .doc(uid)
//           .collection('items')
//           .doc(itemId)
//           .delete();
//     } catch (e) {
//       debugPrint('Error removing item: $e');
//     }
//   }

//   void _calculateTotals() {
//     subtotal = cartItems.fold(
//       0.0,
//       (total, item) => total + (item.price * item.quantity),
//     );

//     // Free delivery for orders above ₹500
//     deliveryFee = subtotal > 500 ? 0.0 : 50.0;

//     // Calculate 18% GST
//     tax = subtotal * 0.18;

//     // Apply discount
//     double discountedSubtotal = subtotal - discount;
//     if (discountedSubtotal < 0) discountedSubtotal = 0;

//     total = discountedSubtotal + deliveryFee + tax;
//     setState(() {});
//   }

//   void _updateQuantity(int index, int change) {
//     HapticFeedback.lightImpact();
//     final item = cartItems[index];
//     final newQuantity = (item.quantity + change).clamp(1, 99);

//     // Update Firebase
//     _updateQuantityInFirebase(item.id, newQuantity);
//   }

//   void _removeItem(int index) {
//     HapticFeedback.mediumImpact();
//     final item = cartItems[index];

//     // Remove from Firebase
//     _removeItemFromFirebase(item.id);

//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text('${item.name} removed from cart'),
//         backgroundColor: Colors.red,
//         duration: const Duration(seconds: 2),
//         action: SnackBarAction(
//           label: 'Undo',
//           textColor: Colors.white,
//           onPressed: () {
//             _addItemToFirebase(item);
//           },
//         ),
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xff0F2027), // Project dark theme
//       body: Container(
//         width: double.infinity,
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             colors: [
//               Color(0xff0F2027),
//               Color(0xff203A43),
//               Color(0xff2C5364),
//             ], // Project gradient
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//           ),
//         ),
//         child: SafeArea(
//           child: FadeTransition(
//             opacity: _fadeAnimation,
//             child: SlideTransition(
//               position: _slideAnimation,
//               child: Column(
//                 children: [
//                   _buildAppBar(),
//                   Expanded(
//                     child: _isLoading
//                         ? _buildLoadingState()
//                         : cartItems.isEmpty
//                         ? _buildEmptyCart()
//                         : _buildCartContent(),
//                   ),
//                   if (cartItems.isNotEmpty) _buildBottomSection(),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildLoadingState() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           CircularProgressIndicator(
//             valueColor: AlwaysStoppedAnimation<Color>(
//               Colors.orange,
//             ), // Project theme
//           ),
//           SizedBox(height: 16),
//           Text(
//             'Loading your cart...',
//             style: TextStyle(
//               fontSize: 16,
//               color: Colors.white.withValues(
//                 alpha: 0.7,
//               ), // White text for dark theme
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildAppBar() {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
//       decoration: BoxDecoration(
//         color: Colors.white.withValues(alpha: 0.1), // Project theme
//         border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.1),
//             blurRadius: 4,
//             offset: Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Row(
//         children: [
//           GestureDetector(
//             onTap: () {
//               HapticFeedback.lightImpact();
//               Navigator.pop(context);
//             },
//             child: Container(
//               padding: const EdgeInsets.all(8),
//               decoration: BoxDecoration(
//                 color: Colors.white.withValues(alpha: 0.2), // Project theme
//                 borderRadius: BorderRadius.circular(12),
//                 border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
//               ),
//               child: const Icon(
//                 Icons.arrow_back,
//                 color: Colors.white, // White for dark theme
//                 size: 24,
//               ),
//             ),
//           ),
//           Expanded(
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 const Text(
//                   'My Cart',
//                   style: TextStyle(
//                     fontSize: 20,
//                     fontWeight: FontWeight.w600,
//                     color: Colors.white, // White text for dark theme
//                   ),
//                 ),
//                 if (cartItems.isNotEmpty) ...[
//                   const SizedBox(width: 8),
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 8,
//                       vertical: 4,
//                     ),
//                     decoration: BoxDecoration(
//                       gradient: LinearGradient(
//                         // Project theme
//                         colors: [Colors.orange, Colors.orange.shade700],
//                       ),
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: Text(
//                       '${cartItems.length}',
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 12,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                 ],
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildCartContent() {
//     return SingleChildScrollView(
//       padding: const EdgeInsets.all(20),
//       child: Column(
//         children: [
//           // Cart Items
//           ...cartItems.asMap().entries.map((entry) {
//             int index = entry.key;
//             CartItem item = entry.value;

//             return TweenAnimationBuilder(
//               duration: Duration(milliseconds: 600 + (index * 100)),
//               tween: Tween<double>(begin: 0, end: 1),
//               builder: (context, double value, child) {
//                 return Transform.translate(
//                   offset: Offset(0, 30 * (1 - value)),
//                   child: Opacity(
//                     opacity: value,
//                     child: _buildCartItem(item, index),
//                   ),
//                 );
//               },
//             );
//           }),

//           const SizedBox(height: 30),

//           // Discount Code Section
//           _buildDiscountSection(),

//           const SizedBox(height: 30),

//           // Enhanced Price Summary
//           _buildEnhancedPriceSummary(),
//         ],
//       ),
//     );
//   }

//   Widget _buildCartItem(CartItem item, int index) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 20),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.white.withValues(alpha: 0.1), // Project theme
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.1),
//             blurRadius: 20,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Row(
//         children: [
//           // Product Image
//           Container(
//             width: 80,
//             height: 80,
//             decoration: BoxDecoration(
//               color: Colors.white.withValues(alpha: 0.1), // Project theme
//               borderRadius: BorderRadius.circular(16),
//             ),
//             child: ClipRRect(
//               borderRadius: BorderRadius.circular(16),
//               child: item.imageUrl.isNotEmpty
//                   ? Image.network(
//                       item.imageUrl,
//                       fit: BoxFit.fill,
//                       errorBuilder: (_, _, _) => Container(
//                         color: Colors.white.withValues(alpha: 0.1),
//                         child: Icon(
//                           Icons.checkroom,
//                           size: 40,
//                           color: Colors.white.withValues(alpha: 0.6),
//                         ),
//                       ),
//                     )
//                   : Container(
//                       color: Colors.white.withValues(alpha: 0.1),
//                       child: Icon(
//                         Icons.checkroom,
//                         size: 40,
//                         color: Colors.white.withValues(alpha: 0.6),
//                       ),
//                     ),
//             ),
//           ),

//           const SizedBox(width: 16),

//           // Product Details
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     Expanded(
//                       child: Text(
//                         item.name,
//                         style: const TextStyle(
//                           fontSize: 18,
//                           fontWeight: FontWeight.w600,
//                           color: Colors.white, // White text for dark theme
//                         ),
//                       ),
//                     ),
//                     GestureDetector(
//                       onTap: () => _removeItem(index),
//                       child: Container(
//                         padding: const EdgeInsets.all(4),
//                         child: const Icon(
//                           Icons.delete_outline,
//                           color: Colors.red,
//                           size: 20,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),

//                 const SizedBox(height: 4),

//                 Text(
//                   item.category,
//                   style: TextStyle(
//                     fontSize: 14,
//                     color: Colors.white.withValues(
//                       alpha: 0.7,
//                     ), // Light white text
//                   ),
//                 ),

//                 const SizedBox(height: 12),

//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     Text(
//                       '₹${item.price.toStringAsFixed(2)}',
//                       style: const TextStyle(
//                         fontSize: 18,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.orange, // Orange accent
//                       ),
//                     ),

//                     // Quantity Controls
//                     Row(
//                       children: [
//                         GestureDetector(
//                           onTap: () => _updateQuantity(index, -1),
//                           child: Container(
//                             width: 32,
//                             height: 32,
//                             decoration: BoxDecoration(
//                               color: Colors.white.withValues(
//                                 alpha: 0.2,
//                               ), // Project theme
//                               borderRadius: BorderRadius.circular(8),
//                               border: Border.all(
//                                 color: Colors.white.withValues(alpha: 0.3),
//                               ),
//                             ),
//                             child: const Icon(
//                               Icons.remove,
//                               color: Colors.white,
//                               size: 16,
//                             ),
//                           ),
//                         ),

//                         Container(
//                           margin: const EdgeInsets.symmetric(horizontal: 12),
//                           child: Text(
//                             '${item.quantity}',
//                             style: const TextStyle(
//                               fontSize: 16,
//                               fontWeight: FontWeight.w600,
//                               color: Colors.white, // White text
//                             ),
//                           ),
//                         ),

//                         GestureDetector(
//                           onTap: () => _updateQuantity(index, 1),
//                           child: Container(
//                             width: 32,
//                             height: 32,
//                             decoration: BoxDecoration(
//                               gradient: LinearGradient(
//                                 // Project theme
//                                 colors: [Colors.orange, Colors.orange.shade700],
//                               ),
//                               borderRadius: BorderRadius.circular(8),
//                             ),
//                             child: const Icon(
//                               Icons.add,
//                               color: Colors.white,
//                               size: 16,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildDiscountSection() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: Colors.white.withValues(alpha: 0.1), // Project theme
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.1),
//             blurRadius: 20,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Row(
//         children: [
//           Expanded(
//             child: TextField(
//               controller: discountController,
//               style: const TextStyle(
//                 fontSize: 16,
//                 color: Colors.white,
//               ), // White text input
//               decoration: InputDecoration(
//                 hintText: 'Enter Discount Code',
//                 hintStyle: TextStyle(
//                   color: Colors.white.withValues(alpha: 0.6),
//                   fontSize: 16,
//                 ),
//                 border: InputBorder.none,
//                 contentPadding: EdgeInsets.zero,
//               ),
//             ),
//           ),

//           const SizedBox(width: 16),

//           GestureDetector(
//             onTap: () {
//               HapticFeedback.lightImpact();
//               // Apply discount logic here
//               if (discountController.text.toLowerCase() == 'save10') {
//                 setState(() {
//                   discount = subtotal * 0.10; // 10% discount
//                 });
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   const SnackBar(
//                     content: Text('10% discount applied!'),
//                     backgroundColor: Colors.green,
//                   ),
//                 );
//               } else {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   const SnackBar(
//                     content: Text('Invalid discount code'),
//                     backgroundColor: Colors.red,
//                   ),
//                 );
//               }
//               _calculateTotals();
//             },
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
//               decoration: BoxDecoration(
//                 gradient: LinearGradient(
//                   // Project theme
//                   colors: [Colors.orange, Colors.orange.shade700],
//                 ),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: const Text(
//                 'Apply',
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontSize: 16,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildEnhancedPriceSummary() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: Colors.white.withValues(alpha: 0.1), // Project theme
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.1),
//             blurRadius: 20,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           _buildPriceRow('Subtotal:', '₹${subtotal.toStringAsFixed(2)}'),
//           const SizedBox(height: 12),
//           _buildPriceRow(
//             'Delivery Fee:',
//             deliveryFee == 0 ? 'FREE' : '₹${deliveryFee.toStringAsFixed(2)}',
//             color: deliveryFee == 0 ? Colors.green : null,
//           ),
//           const SizedBox(height: 12),
//           _buildPriceRow('Tax (18% GST):', '₹${tax.toStringAsFixed(2)}'),
//           const SizedBox(height: 12),
//           _buildPriceRow(
//             'Discount:',
//             '-₹${discount.toStringAsFixed(2)}',
//             color: Colors.green,
//           ),
//           const SizedBox(height: 16),
//           Container(
//             height: 1,
//             color: Colors.white.withValues(alpha: 0.3),
//           ), // Project theme divider
//           const SizedBox(height: 16),
//           _buildPriceRow(
//             'Total:',
//             '₹${total.toStringAsFixed(2)}',
//             isTotal: true,
//           ),
//           if (deliveryFee == 0)
//             Container(
//               margin: const EdgeInsets.only(top: 12),
//               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//               decoration: BoxDecoration(
//                 color: Colors.green.withValues(alpha: 0.1), // Project theme
//                 borderRadius: BorderRadius.circular(20),
//                 border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
//               ),
//               child: const Text(
//                 ' Free delivery on orders above ₹500',
//                 style: TextStyle(
//                   color: Colors.green,
//                   fontSize: 12,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   Widget _buildPriceRow(
//     String label,
//     String amount, {
//     bool isTotal = false,
//     Color? color,
//   }) {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Text(
//           label,
//           style: TextStyle(
//             fontSize: isTotal ? 18 : 16,
//             fontWeight: isTotal ? FontWeight.w600 : FontWeight.normal,
//             color: isTotal
//                 ? Colors.white
//                 : Colors.white.withValues(
//                     alpha: 0.8,
//                   ), // White text for dark theme
//           ),
//         ),
//         Text(
//           amount,
//           style: TextStyle(
//             fontSize: isTotal ? 18 : 16,
//             fontWeight: FontWeight.w600,
//             color:
//                 color ??
//                 (isTotal ? Colors.orange : Colors.white), // Orange for total
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildBottomSection() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: Colors.white.withValues(alpha: 0.1), // Project theme
//         border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.1),
//             blurRadius: 10,
//             offset: Offset(0, -2),
//           ),
//         ],
//       ),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               const Text(
//                 'Total:',
//                 style: TextStyle(
//                   fontSize: 20,
//                   fontWeight: FontWeight.bold,
//                   color: Colors.white, // White text for dark theme
//                 ),
//               ),
//               Text(
//                 '₹${total.toStringAsFixed(2)}',
//                 style: const TextStyle(
//                   fontSize: 24,
//                   fontWeight: FontWeight.bold,
//                   color: Colors.orange, // Orange accent
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 16),
//           GestureDetector(
//             onTap: _isProcessingCheckout ? null : _proceedToCheckout,
//             child: Container(
//               width: double.infinity,
//               height: 56,
//               decoration: BoxDecoration(
//                 gradient: _isProcessingCheckout
//                     ? LinearGradient(
//                         colors: [Colors.grey, Colors.grey.shade600],
//                       )
//                     : LinearGradient(
//                         colors: [Colors.orange, Colors.orange.shade700],
//                       ), // Project theme
//                 borderRadius: BorderRadius.circular(16),
//                 boxShadow: [
//                   BoxShadow(
//                     color: Colors.orange.withValues(alpha: 0.3),
//                     blurRadius: 20,
//                     offset: const Offset(0, 8),
//                   ),
//                 ],
//               ),
//               child: Center(
//                 child: _isProcessingCheckout
//                     ? const CircularProgressIndicator(color: Colors.white)
//                     : const Text(
//                         'Proceed to Checkout',
//                         style: TextStyle(
//                           fontSize: 18,
//                           fontWeight: FontWeight.w600,
//                           color: Colors.white,
//                         ),
//                       ),
//               ),
//             ),
//           ),
//           const SizedBox(height: 8),
//           Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(
//                 Icons.security,
//                 size: 16,
//                 color: Colors.white.withValues(alpha: 0.6),
//               ), // White for dark theme
//               const SizedBox(width: 4),
//               Text(
//                 'Secure checkout with Razorpay',
//                 style: TextStyle(
//                   fontSize: 12,
//                   color: Colors.white.withValues(
//                     alpha: 0.6,
//                   ), // Light white text
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildEmptyCart() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(
//             Icons.shopping_cart_outlined,
//             size: 100,
//             color: Colors.white.withValues(
//               alpha: 0.4,
//             ), // Light white for dark theme
//           ),
//           const SizedBox(height: 20),
//           Text(
//             'Your cart is empty',
//             style: TextStyle(
//               fontSize: 24,
//               fontWeight: FontWeight.w600,
//               color: Colors.white.withValues(
//                 alpha: 0.8,
//               ), // White text for dark theme
//             ),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             'Add some items to get started',
//             style: TextStyle(
//               fontSize: 16,
//               color: Colors.white.withValues(alpha: 0.6), // Light white text
//             ),
//           ),
//           const SizedBox(height: 30),
//           ElevatedButton(
//             onPressed: () => Navigator.pop(context),
//             style: ElevatedButton.styleFrom(
//               backgroundColor: Colors.orange, // Project theme
//               foregroundColor: Colors.white,
//               padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(12),
//               ),
//             ),
//             child: const Text(
//               'Continue Shopping',
//               style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   void _proceedToCheckout() async {
//     debugPrint('Checkout button clicked!');
//     debugPrint('Cart items: ${cartItems.length}');
//     debugPrint('Processing state: $_isProcessingCheckout');

//     // Prevent double-clicks
//     if (_isProcessingCheckout) {
//       debugPrint('Already processing, ignoring click');
//       return;
//     }

//     // Validation
//     if (cartItems.isEmpty) {
//       debugPrint('Cart is empty!');
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Your cart is empty'),
//           backgroundColor: Colors.orange,
//         ),
//       );
//       return;
//     }

//     final uid = _auth.currentUser?.uid;
//     if (uid == null) {
//       debugPrint('User not authenticated!');
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Please sign in to checkout'),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     debugPrint('Starting checkout process...');

//     // Show loading immediately
//     setState(() => _isProcessingCheckout = true);
//     HapticFeedback.mediumImpact();

//     // Add small delay to show loading state
//     await Future.delayed(const Duration(milliseconds: 300));

//     try {
//       debugPrint('Navigating to checkout screen...');

//       // Navigate to checkout
//       if (!mounted) return;
//       final result = await Navigator.push(
//         context,
//         MaterialPageRoute(
//           builder: (context) {
//             debugPrint(
//               'Building CartCheckoutScreen with ${cartItems.length} items',
//             );
//             return CartCheckoutScreen(cartItems: cartItems);
//           },
//         ),
//       );

//       debugPrint('Navigation completed with result: $result');

//       // Handle successful result
//       if (result == 'payment_success') {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(
//               content: Text('Order placed successfully!'),
//               backgroundColor: Colors.orange,
//             ),
//           );
//           Navigator.of(context).popUntil((route) => route.isFirst);
//         }
//       }
//     } catch (e) {
//       debugPrint(' Navigation error: $e');
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
//         );
//       }
//     } finally {
//       // Always reset processing state
//       if (mounted) {
//         debugPrint('Resetting checkout processing state...');
//         setState(() => _isProcessingCheckout = false);
//       }
//     }
//   }
// }

import 'package:advisor_app/data/models/cart_item_model.dart';
import 'package:advisor_app/features/customer/cart/cart_checkout_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Main shopping cart screen widget that shows user cart items
class MyCartScreen extends StatefulWidget {
  final List<CartItem>? initialItems;

  const MyCartScreen({super.key, this.initialItems});

  // Creates state object for cart screen
  @override
  State<MyCartScreen> createState() => _MyCartScreenState();
} // This class is end

// State class that handles cart logic, animations and Firebase operations
class _MyCartScreenState extends State<MyCartScreen>
    with TickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<CartItem> cartItems = [];
  TextEditingController discountController = TextEditingController();
  bool _isLoading = true;
  bool _isProcessingCheckout = false;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  double subtotal = 0.0;
  double discount = 11.00;
  double deliveryFee = 50.0;
  double tax = 0.0;
  double total = 0.0;

  // Called when screen starts - sets up animations and loads cart data
  @override
  void initState() {
    super.initState();
    _initAnimations();
    loadCartItemsFromFirebase();
    _initAnimations();

    Future.delayed(Duration(seconds: 2), () {
      _cleanupInvalidItems();
    });
  } // This function is end

  // Sets up fade and slide animations for smooth screen transitions
  void _initAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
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

    _animationController.forward();
  } // This function is end

  // Disposes animation controllers when screen is destroyed
  @override
  void dispose() {
    _animationController.dispose();
    discountController.dispose();
    super.dispose();
  } // This function is end

  // Loads all cart items from Firebase database and listens for real-time updates
  // Loads all cart items from Firebase database and listens for real-time updates
  Future<void> loadCartItemsFromFirebase() async {
    setState(() => _isLoading = true);

    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        debugPrint('User not authenticated');
        setState(() => _isLoading = false);
        return;
      }

      debugPrint('Loading cart for user: $uid');

      // Listen to real-time cart updates
      _firestore
          .collection('carts')
          .doc(uid)
          .collection('items')
          .snapshots()
          .listen((snapshot) {
            debugPrint(
              'Firebase snapshot received: ${snapshot.docs.length} documents',
            );

            List<CartItem> loadedItems = [];
            Set<String> addedProductIds = {}; // Track added products

            for (var doc in snapshot.docs) {
              final data = doc.data();
              debugPrint('Processing document ${doc.id} with data: $data');

              // Multiple field names check
              final productName =
                  data['itemBrand'] ??
                  data['name'] ??
                  data['productName'] ??
                  data['title'] ??
                  '';

              // Price parsing
              double productPrice = 0.0;
              if (data['itemPrice'] != null) {
                if (data['itemPrice'] is String) {
                  String priceStr = data['itemPrice']
                      .toString()
                      .replaceAll('₹', '')
                      .replaceAll(',', '');
                  productPrice = double.tryParse(priceStr) ?? 0.0;
                } else {
                  productPrice =
                      double.tryParse(data['itemPrice'].toString()) ?? 0.0;
                }
              } else if (data['price'] != null) {
                productPrice = double.tryParse(data['price'].toString()) ?? 0.0;
              }

              debugPrint('Product: $productName, Price: $productPrice');

              // Skip empty/invalid products
              if (productName.trim().isEmpty || productPrice <= 0) {
                debugPrint(
                  'Skipping invalid product - name:$productName, price:$productPrice',
                );
                continue;
              }

              // Check for duplicates using productId
              final productId = data['productId'] ?? doc.id;
              if (addedProductIds.contains(productId)) {
                debugPrint('Skipping duplicate product: $productId');
                continue;
              }

              // ✅ FIXED: Create cart item with shopId parameter
              final cartItem = CartItem(
                id: doc.id,
                name: productName,
                category: data['itemType'] ?? data['category'] ?? 'Fashion',
                price: productPrice,
                quantity: data['quantity'] as int? ?? 1,
                imageUrl: data['itemImagePath'] ?? data['imageUrl'] ?? '',
                productId: productId,
                shopId:
                    data['shopId'] ??
                    'unknown_shop', // ✅ ADDED: Required shopId
              );

              loadedItems.add(cartItem);
              addedProductIds.add(productId); // Mark as added
              debugPrint(
                'Added cart item: ${cartItem.name} - ₹${cartItem.price}',
              );
            }

            // Handle initial items - only if cart is empty from Firebase
            if (widget.initialItems != null && loadedItems.isEmpty) {
              debugPrint(
                'Processing ${widget.initialItems!.length} initial items',
              );

              for (var item in widget.initialItems!) {
                debugPrint(
                  'Checking initial item: ${item.name} - ₹${item.price}',
                );

                // Skip if already processed or invalid
                if (addedProductIds.contains(item.productId) ||
                    item.name.trim().isEmpty ||
                    item.price <= 0) {
                  debugPrint('Skipping initial item: ${item.name}');
                  continue;
                }

                loadedItems.add(item);
                addedProductIds.add(item.productId);
                debugPrint('Added initial item: ${item.name}');

                // Add to Firebase asynchronously
                addItemToFirebase(item);
              }
            }

            debugPrint('Final cart items count: ${loadedItems.length}');

            setState(() {
              cartItems = loadedItems;
              _isLoading = false;
            });
            _calculateTotals();
          });
    } catch (e) {
      debugPrint('Error loading cart items: $e');
      setState(() => _isLoading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading cart: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  } // This function is end
  // This function is end

  // Removes invalid or empty items from Firebase database
  Future<void> _cleanupInvalidItems() async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;

      final snapshot = await _firestore
          .collection('carts')
          .doc(uid)
          .collection('items')
          .get();

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final name = data['itemBrand'] ?? data['name'] ?? '';
        final price =
            double.tryParse(data['itemPrice']?.toString() ?? '0') ?? 0.0;

        if (name.trim().isEmpty || price <= 0) {
          debugPrint(' Deleting invalid item: ${doc.id}');
          await doc.reference.delete();
        }
      }
    } catch (e) {
      debugPrint(' Error cleaning up invalid items: $e');
    }
  } // This function is end

  // Adds new cart item to Firebase database
  // Adds new cart item to Firebase database
  Future<void> addItemToFirebase(CartItem item) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        debugPrint('Cannot add to Firebase - User not authenticated');
        return;
      }

      // Strict validation
      if (item.name.trim().isEmpty || item.price <= 0) {
        debugPrint(
          'Cannot add invalid item to Firebase - name:${item.name}, price:${item.price}',
        );
        return;
      }

      // Check if item already exists in Firebase
      final existingDoc = await _firestore
          .collection('carts')
          .doc(uid)
          .collection('items')
          .doc(item.id)
          .get();

      if (existingDoc.exists) {
        debugPrint('Item already exists in Firebase: ${item.name}');
        return; // Don't add duplicate
      }

      debugPrint('Adding item to Firebase: ${item.name} - ₹${item.price}');

      // ✅ FIXED: Save shopId to Firebase
      await _firestore
          .collection('carts')
          .doc(uid)
          .collection('items')
          .doc(item.id)
          .set({
            'productId': item.productId,
            'itemBrand': item.name,
            'itemType': item.category,
            'itemPrice': item.price.toString(),
            'quantity': item.quantity,
            'itemImagePath': item.imageUrl,
            'imageUrl': item.imageUrl, // Backup field
            'shopId': item.shopId, // ✅ ADDED: Save shopId to Firebase
            'addedAt': FieldValue.serverTimestamp(),
          });

      debugPrint('Successfully added item to Firebase');
    } catch (e) {
      debugPrint('Error adding item to Firebase: $e');
    }
  } // This function is end

  // Updates item quantity in Firebase database
  Future<void> _updateQuantityInFirebase(String itemId, int newQuantity) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;

      await _firestore
          .collection('carts')
          .doc(uid)
          .collection('items')
          .doc(itemId)
          .update({'quantity': newQuantity});
    } catch (e) {
      debugPrint('Error updating quantity: $e');
    }
  } // This function is end

  // Removes item from Firebase database
  Future<void> _removeItemFromFirebase(String itemId) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return;

      await _firestore
          .collection('carts')
          .doc(uid)
          .collection('items')
          .doc(itemId)
          .delete();
    } catch (e) {
      debugPrint('Error removing item: $e');
    }
  } // This function is end

  // Calculates subtotal, tax, delivery fee and total amount
  void _calculateTotals() {
    subtotal = cartItems.fold(
      0.0,
      (total, item) => total + (item.price * item.quantity),
    );

    deliveryFee = subtotal > 500 ? 0.0 : 50.0;

    tax = subtotal * 0.18;

    double discountedSubtotal = subtotal - discount;
    if (discountedSubtotal < 0) discountedSubtotal = 0;

    total = discountedSubtotal + deliveryFee + tax;
    setState(() {});
  } // This function is end

  // Updates item quantity when user taps plus or minus buttons
  void _updateQuantity(int index, int change) {
    HapticFeedback.lightImpact();
    final item = cartItems[index];
    final newQuantity = (item.quantity + change).clamp(1, 99);

    _updateQuantityInFirebase(item.id, newQuantity);
  } // This function is end

  // Removes item from cart with undo option
  void _removeItem(int index) {
    HapticFeedback.mediumImpact();
    final item = cartItems[index];

    _removeItemFromFirebase(item.id);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.name} removed from cart'),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
        action: SnackBarAction(
          label: 'Undo',
          textColor: Colors.white,
          onPressed: () {
            addItemToFirebase(item);
          },
        ),
      ),
    );
  } // This function is end

  // Builds the complete cart screen UI with animations
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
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
              child: Column(
                children: [
                  _buildAppBar(),
                  Expanded(
                    child: _isLoading
                        ? _buildLoadingState()
                        : cartItems.isEmpty
                        ? _buildEmptyCart()
                        : _buildCartContent(),
                  ),
                  if (cartItems.isNotEmpty) _buildBottomSection(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  } // This function is end

  // Shows loading spinner while cart items are being loaded
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
          ),
          SizedBox(height: 16),
          Text(
            'Loading your cart...',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  } // This function is end

  // Builds app bar with back button and cart title with item count
  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              Navigator.pop(context);
            },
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
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'My Cart',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                if (cartItems.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.orange, Colors.orange.shade700],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${cartItems.length}',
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
          ),
        ],
      ),
    );
  } // This function is end

  // Builds scrollable cart content with items, discount and price summary
  Widget _buildCartContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          ...cartItems.asMap().entries.map((entry) {
            int index = entry.key;
            CartItem item = entry.value;

            return TweenAnimationBuilder(
              duration: Duration(milliseconds: 600 + (index * 100)),
              tween: Tween<double>(begin: 0, end: 1),
              builder: (context, double value, child) {
                return Transform.translate(
                  offset: Offset(0, 30 * (1 - value)),
                  child: Opacity(
                    opacity: value,
                    child: _buildCartItem(item, index),
                  ),
                );
              },
            );
          }),

          const SizedBox(height: 30),

          _buildDiscountSection(),

          const SizedBox(height: 30),

          _buildEnhancedPriceSummary(),
        ],
      ),
    );
  } // This function is end

  // Builds individual cart item card with image, name, price and quantity controls
  Widget _buildCartItem(CartItem item, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: item.imageUrl.isNotEmpty
                  ? Image.network(
                      item.imageUrl,
                      fit: BoxFit.fill,
                      errorBuilder: (_, _, _) => Container(
                        color: Colors.white.withValues(alpha: 0.1),
                        child: Icon(
                          Icons.checkroom,
                          size: 40,
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                      ),
                    )
                  : Container(
                      color: Colors.white.withValues(alpha: 0.1),
                      child: Icon(
                        Icons.checkroom,
                        size: 40,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
            ),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _removeItem(index),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        child: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 4),

                Text(
                  item.category,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),

                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '₹${item.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),

                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => _updateQuantity(index, -1),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                            child: const Icon(
                              Icons.remove,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),

                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            '${item.quantity}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),

                        GestureDetector(
                          onTap: () => _updateQuantity(index, 1),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.orange, Colors.orange.shade700],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.add,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  } // This function is end

  // Builds discount code input section with apply button
  Widget _buildDiscountSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: discountController,
              style: const TextStyle(fontSize: 16, color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Enter Discount Code',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 16,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),

          const SizedBox(width: 16),

          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              if (discountController.text.toLowerCase() == 'save10') {
                setState(() {
                  discount = subtotal * 0.10;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('10% discount applied!'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Invalid discount code'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
              _calculateTotals();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.orange, Colors.orange.shade700],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Apply',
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
    );
  } // This function is end

  // Builds detailed price breakdown with subtotal, tax, delivery and total
  Widget _buildEnhancedPriceSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildPriceRow('Subtotal:', '₹${subtotal.toStringAsFixed(2)}'),
          const SizedBox(height: 12),
          _buildPriceRow(
            'Delivery Fee:',
            deliveryFee == 0 ? 'FREE' : '₹${deliveryFee.toStringAsFixed(2)}',
            color: deliveryFee == 0 ? Colors.green : null,
          ),
          const SizedBox(height: 12),
          _buildPriceRow('Tax (18% GST):', '₹${tax.toStringAsFixed(2)}'),
          const SizedBox(height: 12),
          _buildPriceRow(
            'Discount:',
            '-₹${discount.toStringAsFixed(2)}',
            color: Colors.green,
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          _buildPriceRow(
            'Total:',
            '₹${total.toStringAsFixed(2)}',
            isTotal: true,
          ),
          if (deliveryFee == 0)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
              ),
              child: const Text(
                ' Free delivery on orders above ₹500',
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

  // Builds individual price row with label and amount
  Widget _buildPriceRow(
    String label,
    String amount, {
    bool isTotal = false,
    Color? color,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 18 : 16,
            fontWeight: isTotal ? FontWeight.w600 : FontWeight.normal,
            color: isTotal ? Colors.white : Colors.white.withValues(alpha: 0.8),
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            fontSize: isTotal ? 18 : 16,
            fontWeight: FontWeight.w600,
            color: color ?? (isTotal ? Colors.orange : Colors.white),
          ),
        ),
      ],
    );
  } // This function is end

  // Builds bottom section with total amount and checkout button
  Widget _buildBottomSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total:',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                '₹${total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _isProcessingCheckout ? null : _proceedToCheckout,
            child: Container(
              width: double.infinity,
              height: 56,
              decoration: BoxDecoration(
                gradient: _isProcessingCheckout
                    ? LinearGradient(
                        colors: [Colors.grey, Colors.grey.shade600],
                      )
                    : LinearGradient(
                        colors: [Colors.orange, Colors.orange.shade700],
                      ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Center(
                child: _isProcessingCheckout
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Proceed to Checkout',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.security,
                size: 16,
                color: Colors.white.withValues(alpha: 0.6),
              ),
              const SizedBox(width: 4),
              Text(
                'Secure checkout with Razorpay',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  } // This function is end

  // Shows empty cart message with continue shopping button
  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_cart_outlined,
            size: 100,
            color: Colors.white.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 20),
          Text(
            'Your cart is empty',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add some items to get started',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Continue Shopping',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  } // This function is end

  // Handles checkout process with validation and navigation to checkout screen
  void _proceedToCheckout() async {
    debugPrint('Checkout button clicked!');
    debugPrint('Cart items: ${cartItems.length}');
    debugPrint('Processing state: $_isProcessingCheckout');

    if (_isProcessingCheckout) {
      debugPrint('Already processing, ignoring click');
      return;
    }

    if (cartItems.isEmpty) {
      debugPrint('Cart is empty!');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your cart is empty'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      debugPrint('User not authenticated!');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to checkout'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    debugPrint('Starting checkout process...');

    setState(() => _isProcessingCheckout = true);
    HapticFeedback.mediumImpact();

    await Future.delayed(const Duration(milliseconds: 300));

    try {
      debugPrint('Navigating to checkout screen...');

      if (!mounted) return;
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) {
            debugPrint(
              'Building CartCheckoutScreen with ${cartItems.length} items',
            );
            return CartCheckoutScreen(cartItems: cartItems);
          },
        ),
      );

      debugPrint('Navigation completed with result: $result');

      if (result == 'payment_success') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Order placed successfully!'),
              backgroundColor: Colors.orange,
            ),
          );
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
    } catch (e) {
      debugPrint(' Navigation error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        debugPrint('Resetting checkout processing state...');
        setState(() => _isProcessingCheckout = false);
      }
    }
  } // This function is end
} // This class is end
