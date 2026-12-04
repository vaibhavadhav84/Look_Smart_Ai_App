// import 'package:advisor_app/view/StoreOwner/userHomefile/shophomescreen.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:advisor_app/model/shopmodel.dart';
// import 'package:razorpay_flutter/razorpay_flutter.dart'; // ADD THIS IMPORT

// class CheckoutScreen1 extends StatefulWidget {
//   final List<Shopmodel> items;
//   const CheckoutScreen1({super.key, required this.items});

//   @override
//   State<CheckoutScreen1> createState() => _CheckoutScreen1State();
// }

// class _CheckoutScreen1State extends State<CheckoutScreen1> {
//   bool _isProcessing = false;
//   late Razorpay razorpay; // ADD THIS
//   String selectedPaymentMethod = 'razorpay'; // ADD THIS

//   // ADD: Form controllers for user details
//   final TextEditingController _phoneController = TextEditingController();
//   final TextEditingController _addressController = TextEditingController();
//   final TextEditingController _nameController = TextEditingController();

//   @override
//   void initState() {
//     super.initState();
//     _initRazorpay(); // ADD THIS
//     _loadUserData(); // ADD THIS
//   }

//   @override
//   void dispose() {
//     razorpay.clear(); // ADD THIS
//     _phoneController.dispose();
//     _addressController.dispose();
//     _nameController.dispose();
//     super.dispose();
//   }

//   // ADD: Initialize Razorpay
//   void _initRazorpay() {
//     razorpay = Razorpay();
//     razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
//     razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
//     razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
//   }

//   // ADD: Load user data from Firebase
//   Future<void> _loadUserData() async {
//     try {
//       final uid = FirebaseAuth.instance.currentUser?.uid;
//       if (uid != null) {
//         final userDoc = await FirebaseFirestore.instance
//             .collection('users')
//             .doc(uid)
//             .get();

//         if (userDoc.exists) {
//           final data = userDoc.data() ?? {};
//           setState(() {
//             _nameController.text = data['name'] ?? '';
//             _phoneController.text = data['phone'] ?? '';
//             _addressController.text = data['address'] ?? '';
//           });
//         }
//       }
//     } catch (e) {
//       debugPrint('Error loading user data: $e');
//     }
//   }

//   // Enhanced total calculation with tax and delivery
//   // double get subtotal {
//   //   return widget.items.fold(
//   //     0.0,
//   //     (sum, it) => sum + (double.tryParse(it.itemPrice) ?? 0.0),
//   //   );
//   // }
//   double get subtotal {
//     return widget.items.fold(
//       0.0,
//       (total, it) => total + (double.tryParse(it.itemPrice) ?? 0.0),
//     );
//   }

//   double get deliveryFee =>
//       subtotal > 500 ? 0.0 : 50.0; // Free delivery above ₹500
//   double get tax => subtotal * 0.18; // 18% GST
//   double get discount => 11.00; // Fixed discount
//   double get total => subtotal + deliveryFee + tax - discount;

//   // ADD: Payment Success Handler
//   void _handlePaymentSuccess(PaymentSuccessResponse response) async {
//     setState(() => _isProcessing = true);
//     HapticFeedback.mediumImpact();

//     try {
//       final uid = FirebaseAuth.instance.currentUser?.uid;
//       if (uid == null) throw Exception('User not authenticated');

//       // Create comprehensive order in Firebase
//       final orderData = {
//         'orderId': 'ORD_${DateTime.now().millisecondsSinceEpoch}',
//         'userId': uid,
//         'userName': _nameController.text.isNotEmpty
//             ? _nameController.text
//             : 'User',
//         'userPhone': _phoneController.text,
//         'userAddress': _addressController.text,
//         'paymentId': response.paymentId,
//         'paymentSignature': response.signature,
//         'paymentMethod': 'razorpay',
//         'items': widget.items
//             .map(
//               (it) => {
//                 'productId': it.id ?? '',
//                 'name': it.itemBrand,
//                 'description': it.itemDescription,
//                 'price': double.tryParse(it.itemPrice) ?? 0.0,
//                 'image': it.itemImagePath,
//                 'type': it.itemType,
//                 'quantity': 1, // Default quantity
//               },
//             )
//             .toList(),
//         'pricing': {
//           'subtotal': subtotal,
//           'deliveryFee': deliveryFee,
//           'tax': tax,
//           'discount': discount,
//           'total': total,
//         },
//         'status': 'confirmed',
//         'paymentStatus': 'paid',
//         'orderDate': FieldValue.serverTimestamp(),
//         'createdAt': FieldValue.serverTimestamp(),
//         'updatedAt': FieldValue.serverTimestamp(),
//         'estimatedDelivery': DateTime.now()
//             .add(const Duration(days: 3))
//             .toIso8601String(),
//       };

//       await FirebaseFirestore.instance.collection('orders').add(orderData);

//       // Update user data if provided
//       if (_nameController.text.isNotEmpty ||
//           _phoneController.text.isNotEmpty ||
//           _addressController.text.isNotEmpty) {
//         await FirebaseFirestore.instance.collection('users').doc(uid).set({
//           'name': _nameController.text,
//           'phone': _phoneController.text,
//           'address': _addressController.text,
//           'updatedAt': FieldValue.serverTimestamp(),
//         }, SetOptions(merge: true));
//       }

//       // Clear user's cart
//       await _clearUserCart(uid);

//       // Update product inventory
//       for (final item in widget.items) {
//         if (item.id != null) {
//           await FirebaseFirestore.instance
//               .collection('products')
//               .doc(item.id)
//               .update({
//                 'soldCount': FieldValue.increment(1),
//                 'lastOrderDate': FieldValue.serverTimestamp(),
//               });
//         }
//       }

//       setState(() => _isProcessing = false);

//       if (!mounted) return;

//       // Show success dialog
//       _showSuccessDialog(response.paymentId ?? '');
//     } catch (e) {
//       setState(() => _isProcessing = false);
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Order creation failed: $e'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   }

//   // ADD: Payment Error Handler
//   void _handlePaymentError(PaymentFailureResponse response) {
//     HapticFeedback.heavyImpact();
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Row(
//           children: [
//             const Icon(Icons.error, color: Colors.white),
//             const SizedBox(width: 8),
//             Expanded(
//               child: Text(
//                 'Payment Failed: ${response.message}',
//                 style: const TextStyle(fontWeight: FontWeight.w600),
//               ),
//             ),
//           ],
//         ),
//         backgroundColor: Colors.red,
//         duration: const Duration(seconds: 4),
//         action: SnackBarAction(
//           label: 'Retry',
//           textColor: Colors.white,
//           onPressed: () => _processPayment(),
//         ),
//       ),
//     );
//   }

//   // ADD: External Wallet Handler
//   void _handleExternalWallet(ExternalWalletResponse response) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text('External Wallet: ${response.walletName}')),
//     );
//   }

//   // ADD: Success Dialog
//   void _showSuccessDialog(String paymentId) {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (context) => AlertDialog(
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             const Icon(Icons.check_circle, color: Colors.green, size: 80),
//             const SizedBox(height: 16),
//             const Text(
//               'Order Placed Successfully!',
//               style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 8),
//             Text(
//               'Payment ID: $paymentId',
//               style: const TextStyle(color: Colors.grey),
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 8),
//             Text(
//               'Total: ₹${total.toStringAsFixed(2)}',
//               style: const TextStyle(
//                 fontSize: 16,
//                 fontWeight: FontWeight.w600,
//                 color: Colors.green,
//               ),
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 20),
//             ElevatedButton(
//               onPressed: () {
//                 Navigator.of(context).popUntil((route) => route.isFirst);
//               },
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: const Color(0xFF4CAF50),
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//               ),
//               child: const Text(
//                 'Continue Shopping',
//                 style: TextStyle(color: Colors.white),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ADD: Clear user cart
//   Future<void> _clearUserCart(String uid) async {
//     try {
//       final cartRef = FirebaseFirestore.instance
//           .collection('carts')
//           .doc(uid)
//           .collection('items');
//       final cartSnap = await cartRef.get();
//       for (final doc in cartSnap.docs) {
//         await doc.reference.delete();
//       }
//     } catch (e) {
//       debugPrint('Error clearing cart: $e');
//     }
//   }

//   // UPDATED: Process Payment with multiple options
//   Future<void> _processPayment() async {
//     final uid = FirebaseAuth.instance.currentUser?.uid;
//     if (uid == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Please sign in to checkout')),
//       );
//       return;
//     }

//     // Validate required fields
//     if (_phoneController.text.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Please enter phone number')),
//       );
//       return;
//     }

//     if (_addressController.text.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Please enter delivery address')),
//       );
//       return;
//     }

//     HapticFeedback.lightImpact();

//     if (selectedPaymentMethod == 'razorpay') {
//       _startRazorpayPayment();
//     } else if (selectedPaymentMethod == 'cod') {
//       _processCODOrder();
//     }
//   }

//   // ADD: Start Razorpay Payment
//   void _startRazorpayPayment() {
//     var options = {
//       'key': 'rzp_test_1DP5mmOlF5G5ag', // Replace with your Razorpay key
//       'amount': (total * 100).toInt(), // Convert to paise
//       'name': 'Fashion Store',
//       'description': 'Payment for ${widget.items.length} item(s)',
//       'prefill': {
//         'contact': _phoneController.text.isNotEmpty
//             ? _phoneController.text
//             : '9876543210',
//         'email': FirebaseAuth.instance.currentUser?.email ?? 'user@example.com',
//         'name': _nameController.text.isNotEmpty ? _nameController.text : 'User',
//       },
//       'currency': 'INR',
//       'theme': {'color': '#4CAF50'},
//     };

//     try {
//       razorpay.open(options);
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Payment gateway error: $e'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   }

//   // ADD: Process COD Order
//   void _processCODOrder() async {
//     setState(() => _isProcessing = true);

//     try {
//       final uid = FirebaseAuth.instance.currentUser?.uid;
//       if (uid == null) throw Exception('User not authenticated');

//       // Create COD order (similar to payment success but without payment ID)
//       final orderData = {
//         'orderId': 'ORD_${DateTime.now().millisecondsSinceEpoch}',
//         'userId': uid,
//         'userName': _nameController.text.isNotEmpty
//             ? _nameController.text
//             : 'User',
//         'userPhone': _phoneController.text,
//         'userAddress': _addressController.text,
//         'paymentMethod': 'COD',
//         'items': widget.items
//             .map(
//               (it) => {
//                 'productId': it.id ?? '',
//                 'name': it.itemBrand,
//                 'description': it.itemDescription,
//                 'price': double.tryParse(it.itemPrice) ?? 0.0,
//                 'image': it.itemImagePath,
//                 'type': it.itemType,
//                 'quantity': 1,
//               },
//             )
//             .toList(),
//         'pricing': {
//           'subtotal': subtotal,
//           'deliveryFee': deliveryFee,
//           'tax': tax,
//           'discount': discount,
//           'total': total,
//         },
//         'status': 'confirmed',
//         'paymentStatus': 'pending',
//         'orderDate': FieldValue.serverTimestamp(),
//         'createdAt': FieldValue.serverTimestamp(),
//         'estimatedDelivery': DateTime.now()
//             .add(const Duration(days: 3))
//             .toIso8601String(),
//       };

//       await FirebaseFirestore.instance.collection('orders').add(orderData);

//       // Update user data and clear cart (same as above)
//       if (_nameController.text.isNotEmpty ||
//           _phoneController.text.isNotEmpty ||
//           _addressController.text.isNotEmpty) {
//         await FirebaseFirestore.instance.collection('users').doc(uid).set({
//           'name': _nameController.text,
//           'phone': _phoneController.text,
//           'address': _addressController.text,
//           'updatedAt': FieldValue.serverTimestamp(),
//         }, SetOptions(merge: true));
//       }

//       await _clearUserCart(uid);

//       setState(() => _isProcessing = false);

//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('COD Order placed successfully!'),
//           backgroundColor: Colors.green,
//         ),
//       );

//       Navigator.of(context).pushAndRemoveUntil(
//         MaterialPageRoute(builder: (context) => Shoppage()),
//         (route) => false,
//       );
//     } catch (e) {
//       setState(() => _isProcessing = false);
//       if (!mounted) return;

//       ScaffoldMessenger.of(
//         context,
//       ).showSnackBar(SnackBar(content: Text('COD order failed: $e')));
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFFF8F9FA),
//       appBar: AppBar(
//         title: const Text('Checkout'),
//         backgroundColor: Colors.white,
//         foregroundColor: Colors.black,
//         elevation: 1,
//       ),
//       body: SingleChildScrollView(
//         child: Padding(
//           padding: const EdgeInsets.all(20.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // User Details Section
//               _buildUserDetailsSection(),

//               const SizedBox(height: 24),

//               // Items Section
//               _buildItemsSection(),

//               const SizedBox(height: 24),

//               // Payment Method Section
//               _buildPaymentMethodSection(),

//               const SizedBox(height: 24),

//               // Price Summary Section
//               _buildPriceSummary(),

//               const SizedBox(height: 32),

//               // Pay Now Button
//               _buildPayButton(),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   // ADD: Build User Details Section
//   Widget _buildUserDetailsSection() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.04),
//             blurRadius: 20,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             'Delivery Details',
//             style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//           ),
//           const SizedBox(height: 16),

//           TextField(
//             controller: _nameController,
//             decoration: InputDecoration(
//               labelText: 'Full Name',
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               prefixIcon: const Icon(Icons.person),
//             ),
//           ),

//           const SizedBox(height: 16),

//           TextField(
//             controller: _phoneController,
//             keyboardType: TextInputType.phone,
//             decoration: InputDecoration(
//               labelText: 'Phone Number *',
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               prefixIcon: const Icon(Icons.phone),
//             ),
//           ),

//           const SizedBox(height: 16),

//           TextField(
//             controller: _addressController,
//             maxLines: 3,
//             decoration: InputDecoration(
//               labelText: 'Delivery Address *',
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               prefixIcon: const Icon(Icons.location_on),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ADD: Build Items Section
//   Widget _buildItemsSection() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.04),
//             blurRadius: 20,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             'Order Items (${widget.items.length})',
//             style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//           ),
//           const SizedBox(height: 16),

//           ListView.separated(
//             shrinkWrap: true,
//             physics: const NeverScrollableScrollPhysics(),
//             itemCount: widget.items.length,
//             separatorBuilder: (context, index) => const Divider(height: 32),
//             itemBuilder: (context, i) {
//               final it = widget.items[i];
//               return Row(
//                 children: [
//                   Container(
//                     width: 60,
//                     height: 60,
//                     decoration: BoxDecoration(
//                       borderRadius: BorderRadius.circular(8),
//                       color: Colors.grey[200],
//                     ),
//                     child: ClipRRect(
//                       borderRadius: BorderRadius.circular(8),
//                       child: it.itemImagePath.isNotEmpty
//                           ? Image.network(
//                               it.itemImagePath,
//                               fit: BoxFit.cover,
//                               errorBuilder: (_, _, _) =>
//                                   const Icon(Icons.broken_image),
//                             )
//                           : const Icon(Icons.image_not_supported),
//                     ),
//                   ),

//                   const SizedBox(width: 16),

//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           it.itemBrand,
//                           style: const TextStyle(
//                             fontSize: 16,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                         const SizedBox(height: 4),
//                         Text(
//                           it.itemDescription,
//                           style: TextStyle(
//                             fontSize: 14,
//                             color: Colors.grey[600],
//                           ),
//                           maxLines: 2,
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                       ],
//                     ),
//                   ),

//                   Text(
//                     '₹${it.itemPrice}',
//                     style: const TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.green,
//                     ),
//                   ),
//                 ],
//               );
//             },
//           ),
//         ],
//       ),
//     );
//   }

//   // ADD: Build Payment Method Section
//   Widget _buildPaymentMethodSection() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.04),
//             blurRadius: 20,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             'Payment Method',
//             style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//           ),
//           const SizedBox(height: 16),

//           ListTile(
//             contentPadding: EdgeInsets.zero,
//             leading: Radio(
//               value: 'razorpay',
//               // ignore: deprecated_member_use
//               groupValue: selectedPaymentMethod,
//               // ignore: deprecated_member_use
//               onChanged: (value) {
//                 setState(() => selectedPaymentMethod = value!);
//               },
//               activeColor: const Color(0xFF4CAF50),
//             ),
//             title: const Text('Online Payment'),
//             subtitle: const Text('Credit/Debit Card, UPI, Net Banking'),
//             trailing: const Icon(Icons.payment, color: Colors.blue),
//           ),

//           const Divider(),

//           ListTile(
//             contentPadding: EdgeInsets.zero,
//             leading: Radio(
//               value: 'cod',
//               // ignore: deprecated_member_use
//               groupValue: selectedPaymentMethod,
//               // ignore: deprecated_member_use
//               onChanged: (value) {
//                 setState(() => selectedPaymentMethod = value!);
//               },
//               activeColor: const Color(0xFF4CAF50),
//             ),
//             title: const Text('Cash on Delivery'),
//             subtitle: const Text('Pay when you receive the order'),
//             trailing: const Icon(Icons.money, color: Colors.green),
//           ),
//         ],
//       ),
//     );
//   }

//   // ADD: Build Price Summary
//   Widget _buildPriceSummary() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.04),
//             blurRadius: 20,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             'Price Summary',
//             style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//           ),
//           const SizedBox(height: 16),

//           _buildPriceRow('Subtotal', '₹${subtotal.toStringAsFixed(2)}'),
//           _buildPriceRow(
//             'Delivery Fee',
//             deliveryFee == 0 ? 'FREE' : '₹${deliveryFee.toStringAsFixed(2)}',
//           ),
//           _buildPriceRow('Tax (18% GST)', '₹${tax.toStringAsFixed(2)}'),
//           _buildPriceRow('Discount', '-₹${discount.toStringAsFixed(2)}'),

//           const Divider(height: 24),

//           _buildPriceRow(
//             'Total Amount',
//             '₹${total.toStringAsFixed(2)}',
//             isTotal: true,
//           ),

//           if (deliveryFee == 0)
//             Container(
//               margin: const EdgeInsets.only(top: 12),
//               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//               decoration: BoxDecoration(
//                 color: Colors.green[50],
//                 borderRadius: BorderRadius.circular(20),
//                 border: Border.all(color: Colors.green[200]!),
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

//   Widget _buildPriceRow(String label, String amount, {bool isTotal = false}) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 4),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(
//             label,
//             style: TextStyle(
//               fontSize: isTotal ? 18 : 16,
//               fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
//               color: isTotal ? Colors.black : Colors.grey[700],
//             ),
//           ),
//           Text(
//             amount,
//             style: TextStyle(
//               fontSize: isTotal ? 18 : 16,
//               fontWeight: FontWeight.bold,
//               color: isTotal ? const Color(0xFF4CAF50) : Colors.black,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ADD: Build Pay Button
//   Widget _buildPayButton() {
//     return SizedBox(
//       width: double.infinity,
//       height: 56,
//       child: ElevatedButton(
//         onPressed: _isProcessing ? null : _processPayment,
//         style: ElevatedButton.styleFrom(
//           backgroundColor: const Color(0xFF4CAF50),
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(16),
//           ),
//         ),
//         child: _isProcessing
//             ? const CircularProgressIndicator(color: Colors.white)
//             : Text(
//                 selectedPaymentMethod == 'cod'
//                     ? 'Place Order (COD)'
//                     : 'Pay ₹${total.toStringAsFixed(2)}',
//                 style: const TextStyle(
//                   fontSize: 18,
//                   fontWeight: FontWeight.w600,
//                   color: Colors.white,
//                 ),
//               ),
//       ),
//     );
//   }
// }

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:advisor_app/data/models/shop_item_model.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class CheckoutScreen1 extends StatefulWidget {
  final List<Shopmodel> items;
  const CheckoutScreen1({super.key, required this.items});

  @override
  State<CheckoutScreen1> createState() => _CheckoutScreen1State();
}

class _CheckoutScreen1State extends State<CheckoutScreen1> {
  bool _isProcessing = false;
  late Razorpay razorpay;
  String selectedPaymentMethod = 'razorpay';

  // Form controllers for user details
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initRazorpay();
    _loadUserData();
  }

  @override
  void dispose() {
    razorpay.clear();
    _phoneController.dispose();
    _addressController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  // Initialize Razorpay
  void _initRazorpay() {
    razorpay = Razorpay();
    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  // ✅ ENHANCED: Load user data from Firebase with fallback
  Future<void> _loadUserData() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();

        if (userDoc.exists) {
          final data = userDoc.data() ?? {};
          setState(() {
            _nameController.text = data['name'] ?? data['displayName'] ?? '';
            _phoneController.text = data['phone'] ?? '';
            _addressController.text = data['address'] ?? '';
          });
        }

        // Also check Firebase Auth user profile
        final user = FirebaseAuth.instance.currentUser;
        if (user != null && _nameController.text.isEmpty) {
          _nameController.text =
              user.displayName ?? user.email?.split('@')[0] ?? '';
        }
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  // Enhanced total calculation with tax and delivery
  double get subtotal {
    return widget.items.fold(
      0.0,
      (total, it) => total + (double.tryParse(it.itemPrice) ?? 0.0),
    );
  }

  double get deliveryFee => subtotal > 500 ? 0.0 : 50.0;
  double get tax => subtotal * 0.18;
  double get discount => 11.00;
  double get total => subtotal + deliveryFee + tax - discount;

  // ✅ ENHANCED: Payment Success Handler with complete customer information
  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    setState(() => _isProcessing = true);
    HapticFeedback.mediumImpact();

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('User not authenticated');

      // ✅ Get complete customer information
      final currentUser = FirebaseAuth.instance.currentUser!;
      final customerName = _nameController.text.isNotEmpty
          ? _nameController.text
          : (currentUser.displayName ??
                currentUser.email?.split('@')[0] ??
                'Customer');
      final customerEmail = currentUser.email ?? '';
      final customerPhone = _phoneController.text;
      final customerAddress = _addressController.text;

      // ✅ Generate order ID
      final orderId = 'ORD_${DateTime.now().millisecondsSinceEpoch}';

      debugPrint('🛒 Creating order with complete customer info');
      debugPrint(
        'Customer: $customerName, Email: $customerEmail, Phone: $customerPhone',
      );

      // ✅ ENHANCED: Create comprehensive order with complete customer information
      final orderData = {
        'orderId': orderId,
        'userId': uid,

        // ✅ ENHANCED: Complete Customer Information (CRITICAL for shop owners)
        'customerName': customerName,
        'customerEmail': customerEmail,
        'customerPhone': customerPhone,
        'customerAddress': customerAddress,

        // Legacy fields for backward compatibility
        'userName': customerName,
        'userPhone': customerPhone,
        'userAddress': customerAddress,

        // Payment information
        'paymentId': response.paymentId,
        'paymentSignature': response.signature,
        'paymentMethod': 'Razorpay',
        'paymentStatus': 'completed',

        // Items information
        'items': widget.items
            .map(
              (it) => {
                'productId': it.id ?? '',
                'itemBrand': it.itemBrand,
                'itemDescription': it.itemDescription,
                'itemPrice': double.tryParse(it.itemPrice) ?? 0.0,
                'itemImagePath': it.itemImagePath,
                'itemType': it.itemType,
                'quantity': 1,
                'shopId': it.shopId ?? '', // Shop owner ID for filtering
                // Alternative field names for compatibility
                'name': it.itemBrand,
                'description': it.itemDescription,
                'price': double.tryParse(it.itemPrice) ?? 0.0,
                'image': it.itemImagePath,
                'type': it.itemType,
              },
            )
            .toList(),

        // Pricing information
        'subtotal': subtotal,
        'deliveryFee': deliveryFee,
        'tax': tax,
        'discount': discount,
        'total': total,

        // Alternative pricing structure
        'pricing': {
          'subtotal': subtotal,
          'deliveryFee': deliveryFee,
          'tax': tax,
          'discount': discount,
          'total': total,
        },

        // Order status and delivery information
        'orderStatus': 'confirmed',
        'status': 'confirmed', // Alternative field
        'address': customerAddress,
        'phone': customerPhone,
        'instructions': 'Online payment completed',

        // Timestamps
        'orderDate': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'estimatedDelivery': DateTime.now()
            .add(const Duration(days: 3))
            .toIso8601String(),
      };

      // ✅ Save to main orders collection
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .set(orderData);

      // ✅ ALSO save to shop owner's subcollection for easy access
      for (final item in widget.items) {
        if (item.shopId != null && item.shopId!.isNotEmpty) {
          try {
            await FirebaseFirestore.instance
                .collection('shops')
                .doc(item.shopId)
                .collection('orders')
                .doc(orderId)
                .set(orderData);
            debugPrint('✅ Order saved to shop ${item.shopId} subcollection');
          } catch (e) {
            debugPrint('⚠️ Could not save to shop subcollection: $e');
          }
        }
      }

      // Update user profile with complete information
      if (_nameController.text.isNotEmpty ||
          _phoneController.text.isNotEmpty ||
          _addressController.text.isNotEmpty) {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'name': customerName,
          'phone': customerPhone,
          'address': customerAddress,
          'email': customerEmail,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      // Clear user's cart
      await _clearUserCart(uid);

      // Update product inventory
      for (final item in widget.items) {
        if (item.id != null) {
          await FirebaseFirestore.instance
              .collection('products')
              .doc(item.id)
              .update({
                'soldCount': FieldValue.increment(1),
                'lastOrderDate': FieldValue.serverTimestamp(),
              });
        }
      }

      setState(() => _isProcessing = false);

      if (!mounted) return;

      // ✅ Show enhanced success dialog with customer info
      _showSuccessDialog(response.paymentId ?? '', customerName);
    } catch (e) {
      setState(() => _isProcessing = false);
      if (!mounted) return;

      debugPrint('❌ Order creation failed: $e');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red,
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(child: Text('Order creation failed: $e')),
            ],
          ),
        ),
      );
    }
  }

  // Payment Error Handler
  void _handlePaymentError(PaymentFailureResponse response) {
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Payment Failed: ${response.message}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Retry',
          textColor: Colors.white,
          onPressed: () => _processPayment(),
        ),
      ),
    );
  }

  // External Wallet Handler
  void _handleExternalWallet(ExternalWalletResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('External Wallet: ${response.walletName}')),
    );
  }

  // ✅ ENHANCED: Success Dialog with customer confirmation
  void _showSuccessDialog(String paymentId, String customerName) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white.withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.1),
                Colors.white.withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 80),
              const SizedBox(height: 16),
              const Text(
                'Order Placed Successfully!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // ✅ Customer confirmation
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    Text(
                      'Hello $customerName!',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Your order details have been sent to the shop owner.',
                      style: TextStyle(fontSize: 12, color: Colors.black87),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),
              Text(
                'Payment ID: $paymentId',
                style: TextStyle(color: Colors.grey[700], fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Total: ₹${total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.green,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        // Navigate to orders screen
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.orange),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Track Order',
                        style: TextStyle(color: Colors.orange),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Continue Shopping',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Clear user cart
  Future<void> _clearUserCart(String uid) async {
    try {
      final cartRef = FirebaseFirestore.instance
          .collection('carts')
          .doc(uid)
          .collection('items');
      final cartSnap = await cartRef.get();
      for (final doc in cartSnap.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      debugPrint('Error clearing cart: $e');
    }
  }

  // Process Payment with multiple options
  Future<void> _processPayment() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to checkout')),
      );
      return;
    }

    // ✅ ENHANCED: Better validation with user feedback
    if (_phoneController.text.isEmpty || _phoneController.text.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid 10-digit phone number'),
        ),
      );
      return;
    }

    if (_addressController.text.isEmpty ||
        _addressController.text.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a complete delivery address'),
        ),
      );
      return;
    }

    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your full name')),
      );
      return;
    }

    HapticFeedback.lightImpact();

    if (selectedPaymentMethod == 'razorpay') {
      _startRazorpayPayment();
    } else if (selectedPaymentMethod == 'cod') {
      _processCODOrder();
    }
  }

  // Start Razorpay Payment
  void _startRazorpayPayment() {
    var options = {
      'key': 'rzp_test_RT2zRX6ItI1jWr',
      'amount': (total * 100).toInt(),
      'name': 'Fashion Store',
      'description': 'Payment for ${widget.items.length} item(s)',
      'prefill': {
        'contact': _phoneController.text,
        'email': FirebaseAuth.instance.currentUser?.email ?? '',
        'name': _nameController.text,
      },
      'currency': 'INR',
      'theme': {'color': '#4CAF50'},
    };

    try {
      razorpay.open(options);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment gateway error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ✅ ENHANCED: Process COD Order with complete customer information
  void _processCODOrder() async {
    setState(() => _isProcessing = true);

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw Exception('User not authenticated');

      // ✅ Get complete customer information
      final currentUser = FirebaseAuth.instance.currentUser!;
      final customerName = _nameController.text.isNotEmpty
          ? _nameController.text
          : (currentUser.displayName ??
                currentUser.email?.split('@')[0] ??
                'Customer');
      final customerEmail = currentUser.email ?? '';
      final customerPhone = _phoneController.text;
      final customerAddress = _addressController.text;

      // ✅ Generate order ID
      final orderId = 'ORD_${DateTime.now().millisecondsSinceEpoch}';

      debugPrint('🛒 Creating COD order with complete customer info');
      debugPrint(
        'Customer: $customerName, Email: $customerEmail, Phone: $customerPhone',
      );

      // ✅ ENHANCED: Create COD order with complete customer information
      final orderData = {
        'orderId': orderId,
        'userId': uid,

        // ✅ ENHANCED: Complete Customer Information (CRITICAL for COD orders)
        'customerName': customerName,
        'customerEmail': customerEmail,
        'customerPhone': customerPhone,
        'customerAddress': customerAddress,

        // Legacy fields for backward compatibility
        'userName': customerName,
        'userPhone': customerPhone,
        'userAddress': customerAddress,

        // Payment information
        'paymentMethod': 'COD',
        'paymentStatus': 'pending',
        'codAmount': total,
        'codCollected': false,

        // Items information
        'items': widget.items
            .map(
              (it) => {
                'productId': it.id ?? '',
                'itemBrand': it.itemBrand,
                'itemDescription': it.itemDescription,
                'itemPrice': double.tryParse(it.itemPrice) ?? 0.0,
                'itemImagePath': it.itemImagePath,
                'itemType': it.itemType,
                'quantity': 1,
                'shopId': it.shopId ?? '', // Shop owner ID for filtering
                // Alternative field names for compatibility
                'name': it.itemBrand,
                'description': it.itemDescription,
                'price': double.tryParse(it.itemPrice) ?? 0.0,
                'image': it.itemImagePath,
                'type': it.itemType,
              },
            )
            .toList(),

        // Pricing information
        'subtotal': subtotal,
        'deliveryFee': deliveryFee,
        'tax': tax,
        'discount': discount,
        'total': total,

        // Alternative pricing structure
        'pricing': {
          'subtotal': subtotal,
          'deliveryFee': deliveryFee,
          'tax': tax,
          'discount': discount,
          'total': total,
        },

        // Order status and delivery information
        'orderStatus': 'pending', // COD orders start as pending
        'status': 'pending',
        'address': customerAddress,
        'phone': customerPhone,
        'instructions':
            'Cash on Delivery - Collect ₹${total.toStringAsFixed(2)}',
        'deliveryNotes':
            'COD Order - Customer will pay ₹${total.toStringAsFixed(2)} at delivery',

        // Timestamps
        'orderDate': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'estimatedDelivery': DateTime.now()
            .add(const Duration(days: 3))
            .toIso8601String(),
      };

      // ✅ Save to main orders collection
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .set(orderData);

      // ✅ ALSO save to shop owner's subcollection for easy access
      for (final item in widget.items) {
        if (item.shopId != null && item.shopId!.isNotEmpty) {
          try {
            await FirebaseFirestore.instance
                .collection('shops')
                .doc(item.shopId)
                .collection('orders')
                .doc(orderId)
                .set(orderData);
            debugPrint(
              '✅ COD order saved to shop ${item.shopId} subcollection',
            );
          } catch (e) {
            debugPrint('⚠️ Could not save COD order to shop subcollection: $e');
          }
        }
      }

      // Update user profile
      if (_nameController.text.isNotEmpty ||
          _phoneController.text.isNotEmpty ||
          _addressController.text.isNotEmpty) {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'name': customerName,
          'phone': customerPhone,
          'address': customerAddress,
          'email': customerEmail,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await _clearUserCart(uid);

      setState(() => _isProcessing = false);

      if (!mounted) return;

      // ✅ Show COD success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          duration: const Duration(seconds: 3),
          content: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutBack,
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green, Colors.green.shade700],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.white),
                          const SizedBox(width: 10),
                          const Text(
                            'COD Order placed successfully!',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Shop owner will contact you at $customerPhone',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );

      // Clear form fields
      setState(() {
        _phoneController.clear();
        _addressController.clear();
        _nameController.clear();
      });

      // Navigate back after delay
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      });
    } catch (e) {
      setState(() => _isProcessing = false);
      if (!mounted) return;

      debugPrint('❌ COD order creation failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('COD order failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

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
          child: Column(
            children: [
              // Enhanced AppBar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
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
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Checkout',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                      child: const Icon(
                        Icons.security,
                        color: Colors.green,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildUserDetailsSection(),
                        const SizedBox(height: 24),
                        _buildItemsSection(),
                        const SizedBox(height: 24),
                        _buildPaymentMethodSection(),
                        const SizedBox(height: 24),
                        _buildPriceSummary(),
                        const SizedBox(height: 32),
                        _buildPayButton(),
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

  // Build User Details Section
  Widget _buildUserDetailsSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.person, color: Colors.blue, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Customer Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _nameController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Full Name *',
              labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.orange),
              ),
              prefixIcon: Icon(
                Icons.person,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),

          const SizedBox(height: 16),

          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Phone Number *',
              labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.orange),
              ),
              prefixIcon: Icon(
                Icons.phone,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),

          const SizedBox(height: 16),

          TextField(
            controller: _addressController,
            maxLines: 3,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Delivery Address *',
              labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.orange),
              ),
              prefixIcon: Icon(
                Icons.location_on,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Build Items Section
  Widget _buildItemsSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Order Items (${widget.items.length})',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),

          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.items.length,
            separatorBuilder: (context, index) =>
                Divider(height: 32, color: Colors.white.withValues(alpha: 0.3)),
            itemBuilder: (context, i) {
              final it = widget.items[i];
              return Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: it.itemImagePath.isNotEmpty
                          ? Image.network(
                              it.itemImagePath,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.broken_image,
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            )
                          : Icon(
                              Icons.image_not_supported,
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                    ),
                  ),

                  const SizedBox(width: 16),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          it.itemBrand,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          it.itemDescription,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  Text(
                    '₹${it.itemPrice}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // Build Payment Method Section
  Widget _buildPaymentMethodSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Payment Method',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),

          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Radio(
              value: 'razorpay',
              // ignore: deprecated_member_use
              groupValue: selectedPaymentMethod,
              // ignore: deprecated_member_use
              onChanged: (value) {
                setState(() => selectedPaymentMethod = value!);
              },
              activeColor: Colors.orange,
              fillColor: WidgetStateProperty.resolveWith<Color>((
                Set<WidgetState> states,
              ) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.orange;
                }
                return Colors.white.withValues(alpha: 0.6);
              }),
            ),
            title: const Text(
              'Online Payment',
              style: TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              'Credit/Debit Card, UPI, Net Banking',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
            ),
            trailing: Icon(
              Icons.payment,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),

          Divider(color: Colors.white.withValues(alpha: 0.3)),

          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Radio(
              value: 'cod',
              // ignore: deprecated_member_use
              groupValue: selectedPaymentMethod,
              // ignore: deprecated_member_use
              onChanged: (value) {
                setState(() => selectedPaymentMethod = value!);
              },
              activeColor: Colors.orange,
              fillColor: WidgetStateProperty.resolveWith<Color>((
                Set<WidgetState> states,
              ) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.orange;
                }
                return Colors.white.withValues(alpha: 0.6);
              }),
            ),
            title: const Text(
              'Cash on Delivery',
              style: TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              'Pay when you receive the order',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
            ),
            trailing: Icon(
              Icons.money,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  // Build Price Summary
  Widget _buildPriceSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Price Summary',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),

          _buildPriceRow('Subtotal', '₹${subtotal.toStringAsFixed(2)}'),
          _buildPriceRow(
            'Delivery Fee',
            deliveryFee == 0 ? 'FREE' : '₹${deliveryFee.toStringAsFixed(2)}',
          ),
          _buildPriceRow('Tax (18% GST)', '₹${tax.toStringAsFixed(2)}'),
          _buildPriceRow('Discount', '-₹${discount.toStringAsFixed(2)}'),

          Divider(height: 24, color: Colors.white.withValues(alpha: 0.3)),

          _buildPriceRow(
            'Total Amount',
            '₹${total.toStringAsFixed(2)}',
            isTotal: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, String amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 18 : 16,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isTotal
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.8),
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: isTotal ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: isTotal ? Colors.orange : Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // Build Pay Button
  Widget _buildPayButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isProcessing ? null : _processPayment,
        style: ElevatedButton.styleFrom(
          backgroundColor: _isProcessing ? Colors.grey : Colors.orange,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          shadowColor: Colors.orange.withValues(alpha: 0.3),
          elevation: 8,
        ),
        child: _isProcessing
            ? const CircularProgressIndicator(color: Colors.white)
            : Text(
                selectedPaymentMethod == 'cod'
                    ? 'Place Order (COD) - ₹${total.toStringAsFixed(2)}'
                    : 'Pay ₹${total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}
