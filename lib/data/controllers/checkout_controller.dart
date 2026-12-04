import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class CheckoutController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late Razorpay _razorpay;

  //  State variables
  bool _isProcessing = false;
  int _currentStep = 0;
  String _selectedAddress = 'Home';
  String _selectedPaymentMethod = 'Razorpay';
  String _deliveryInstructions = '';

  //  Controllers
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController instructionsController = TextEditingController();

  //  Getters
  bool get isProcessing => _isProcessing;
  int get currentStep => _currentStep;
  String get selectedAddress => _selectedAddress;
  String get selectedPaymentMethod => _selectedPaymentMethod;
  String get deliveryInstructions => _deliveryInstructions;

  //  Price Calculations
  double calculateSubtotal(List items) {
    return items.fold(
      0.0,
      (total, item) => total + (item.price * item.quantity),
    );
  }

  double calculateDeliveryFee(double subtotal) => subtotal > 500 ? 0.0 : 50.0;
  double calculateTax(double subtotal) => subtotal * 0.18;
  double calculateDiscount() => 11.00;

  double calculateTotal(List items) {
    final subtotal = calculateSubtotal(items);
    final delivery = calculateDeliveryFee(subtotal);
    final tax = calculateTax(subtotal);
    final discount = calculateDiscount();
    return subtotal + delivery + tax - discount;
  }

  // 🔹 Initialize Razorpay
  void initializeRazorpay({
    required Function(PaymentSuccessResponse) onSuccess,
    required Function(PaymentFailureResponse) onError,
    required Function(ExternalWalletResponse) onWallet,
  }) {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, onSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, onError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, onWallet);
  }

  //  ENHANCED: Load user info with proper customer data
  Future<Map<String, dynamic>?> loadUserData() async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid != null) {
        final userDoc = await _firestore.collection('users').doc(uid).get();
        if (userDoc.exists) {
          final data = userDoc.data() ?? {};
          phoneController.text = data['phone'] ?? '';
          addressController.text = data['address'] ?? 'Enter your address';

          // Return user data for order creation
          return {
            'customerName': data['name'] ?? data['displayName'] ?? 'Customer',
            'customerEmail':
                _auth.currentUser?.email ??
                data['email'] ??
                'unknown@email.com',
            'customerPhone': data['phone'] ?? phoneController.text,
          };
        }
      }

      // Fallback customer data
      return {
        'customerName': _auth.currentUser?.displayName ?? 'Customer',
        'customerEmail': _auth.currentUser?.email ?? 'unknown@email.com',
        'customerPhone': phoneController.text,
      };
    } catch (e) {
      debugPrint('Error loading user data: $e');

      // Return minimal customer data
      return {
        'customerName': 'Customer',
        'customerEmail': _auth.currentUser?.email ?? 'unknown@email.com',
        'customerPhone': phoneController.text,
      };
    }
  }

  // 🔹 Step control
  void nextStep(VoidCallback updateUI) {
    if (_currentStep < 2) {
      _currentStep++;
      updateUI();
    }
  }

  void previousStep(VoidCallback updateUI) {
    if (_currentStep > 0) {
      _currentStep--;
      updateUI();
    }
  }

  // 🔹 Update selections
  void updateSelectedAddress(String address, VoidCallback updateUI) {
    _selectedAddress = address;
    updateUI();
  }

  void updateSelectedPaymentMethod(String method, VoidCallback updateUI) {
    _selectedPaymentMethod = method;
    updateUI();
  }

  void updateDeliveryInstructions(String instructions) {
    _deliveryInstructions = instructions;
  }

  // 🔹 Razorpay Payment
  void startRazorpayPayment(List items) {
    final total = calculateTotal(items);
    var options = {
      'key': 'rzp_test_RT2zRX6ItI1jWr',
      'amount': (total * 100).toInt(),
      'name': 'Fashion Store',
      'description': 'Payment for ${items.length} item(s)',
      'prefill': {
        'contact': phoneController.text.isNotEmpty
            ? phoneController.text
            : '9999999999',
        'email': _auth.currentUser?.email ?? 'test@example.com',
      },
      'currency': 'INR',
      'theme': {'color': '#4CAF50'},
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Razorpay error: $e');
    }
  }

  //  ENHANCED: Online Payment Success with complete customer info
  Future processSuccessfulPayment(
    List items,
    PaymentSuccessResponse response,
    VoidCallback updateUI,
    VoidCallback onSuccess,
  ) async {
    _isProcessing = true;
    updateUI();

    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception('User not authenticated');

      // ✅ Get complete customer data
      final customerData = await loadUserData();

      // ✅ Generate order ID
      final orderId = 'ORD_${DateTime.now().millisecondsSinceEpoch}';

      debugPrint('🛒 Creating order with customer data: $customerData');

      // ✅ Enhanced order data with complete customer information
      final orderData = {
        'orderId': orderId,
        'userId': uid,

        // ✅ Customer Information (CRITICAL for shop owner to see)
        'customerName': customerData?['customerName'] ?? 'Customer',
        'customerEmail':
            customerData?['customerEmail'] ??
            _auth.currentUser?.email ??
            'unknown@email.com',
        'customerPhone': phoneController.text.isNotEmpty
            ? phoneController.text
            : customerData?['customerPhone'] ?? 'Not provided',

        // ✅ Shop and Items
        'shopId': items.isNotEmpty ? items.first.shopId : null,
        'items': items.map((item) => item.toFirestore()).toList(),

        // ✅ Pricing
        'subtotal': calculateSubtotal(items),
        'deliveryFee': calculateDeliveryFee(calculateSubtotal(items)),
        'tax': calculateTax(calculateSubtotal(items)),
        'discount': calculateDiscount(),
        'total': calculateTotal(items),

        // ✅ Delivery Information
        'address': addressController.text.isNotEmpty
            ? addressController.text
            : 'Address not provided',
        'phone': phoneController.text.isNotEmpty
            ? phoneController.text
            : 'Phone not provided',
        'instructions': _deliveryInstructions.isNotEmpty
            ? _deliveryInstructions
            : 'No special instructions',
        'selectedAddress': _selectedAddress,

        // ✅ Payment Information
        'paymentMethod': _selectedPaymentMethod,
        'paymentStatus': 'completed',
        'paymentId': response.paymentId,
        'signature': response.signature,

        // ✅ Order Status & Timestamps
        'orderStatus': 'confirmed',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'estimatedDelivery': DateTime.now()
            .add(const Duration(days: 3))
            .toIso8601String(),
      };

      // Save order to main orders collection
      await _firestore.collection('orders').doc(orderId).set(orderData);

      // ✅ ALSO save to shop owner's subcollection for easy access
      if (items.isNotEmpty && items.first.shopId != null) {
        final shopId = items.first.shopId;
        try {
          await _firestore
              .collection('shops')
              .doc(shopId)
              .collection('orders')
              .doc(orderId)
              .set(orderData);
          debugPrint('✅ Order also saved to shop subcollection: $shopId');
        } catch (e) {
          debugPrint('⚠️ Failed to save to shop subcollection: $e');
          // Continue anyway, main order is saved
        }
      }

      await _clearCart(uid);

      _isProcessing = false;
      updateUI();

      debugPrint('✅ Online order created successfully: $orderId');
      onSuccess();
    } catch (e, st) {
      _isProcessing = false;
      updateUI();
      log('❌ Order creation failed: $e');
      log(st.toString());
      rethrow;
    }
  }

  // ✅ ENHANCED: COD Payment with complete customer info
  Future processCODOrder(List items, VoidCallback updateUI) async {
    _isProcessing = true;
    updateUI();

    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception('User not authenticated');

      // ✅ Get complete customer data
      final customerData = await loadUserData();

      // ✅ Generate order ID
      final orderId = 'ORD_${DateTime.now().millisecondsSinceEpoch}';

      debugPrint('🛒 Creating COD order with customer data: $customerData');

      // ✅ Enhanced COD order data with complete customer information
      final orderData = {
        'orderId': orderId,
        'userId': uid,

        // ✅ Customer Information (CRITICAL for COD orders)
        'customerName': customerData?['customerName'] ?? 'Customer',
        'customerEmail':
            customerData?['customerEmail'] ??
            _auth.currentUser?.email ??
            'unknown@email.com',
        'customerPhone': phoneController.text.isNotEmpty
            ? phoneController.text
            : customerData?['customerPhone'] ?? 'Not provided',

        // ✅ Shop and Items
        'shopId': items.isNotEmpty ? items.first.shopId : null,
        'items': items.map((item) => item.toFirestore()).toList(),

        // ✅ Pricing
        'subtotal': calculateSubtotal(items),
        'deliveryFee': calculateDeliveryFee(calculateSubtotal(items)),
        'tax': calculateTax(calculateSubtotal(items)),
        'discount': calculateDiscount(),
        'total': calculateTotal(items),

        // ✅ Delivery Information (EXTRA IMPORTANT for COD)
        'address': addressController.text.isNotEmpty
            ? addressController.text
            : 'Address not provided',
        'phone': phoneController.text.isNotEmpty
            ? phoneController.text
            : 'Phone not provided',
        'instructions': _deliveryInstructions.isNotEmpty
            ? _deliveryInstructions
            : 'No special instructions',
        'selectedAddress': _selectedAddress,

        // ✅ Payment Information
        'paymentMethod': 'COD',
        'paymentStatus': 'pending', // Will be completed on delivery
        'paymentId': null,
        'signature': null,

        // ✅ Order Status & Timestamps
        'orderStatus': 'pending', // COD orders start as pending
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'estimatedDelivery': DateTime.now()
            .add(const Duration(days: 3))
            .toIso8601String(),

        // ✅ COD specific fields
        'codAmount': calculateTotal(items),
        'codCollected': false,
        'deliveryNotes':
            'Cash on Delivery - Collect ₹${calculateTotal(items).toStringAsFixed(2)}',
      };

      // Save order to main orders collection
      await _firestore.collection('orders').doc(orderId).set(orderData);

      // ✅ ALSO save to shop owner's subcollection for easy access
      if (items.isNotEmpty && items.first.shopId != null) {
        final shopId = items.first.shopId;
        try {
          await _firestore
              .collection('shops')
              .doc(shopId)
              .collection('orders')
              .doc(orderId)
              .set(orderData);
          debugPrint('✅ COD order also saved to shop subcollection: $shopId');
        } catch (e) {
          debugPrint('⚠️ Failed to save COD order to shop subcollection: $e');
          // Continue anyway, main order is saved
        }
      }

      await _clearCart(uid);

      _isProcessing = false;
      updateUI();

      debugPrint('✅ COD order created successfully: $orderId');
    } catch (e, st) {
      _isProcessing = false;
      updateUI();
      log('❌ COD order creation failed: $e');
      log(st.toString());
      rethrow;
    }
  }

  // 🔹 Clear Cart
  Future _clearCart(String uid) async {
    final cartRef = _firestore.collection('carts').doc(uid).collection('items');
    try {
      final snap = await cartRef.get();
      for (var doc in snap.docs) {
        await doc.reference.delete();
      }
      log('✅ Cart cleared successfully for user: $uid');
    } catch (e) {
      log('⚠️ Error clearing cart: $e');
    }
  }

  // ✅ ENHANCED: Validation with better feedback
  bool validateDeliveryDetails() {
    final phoneValid =
        phoneController.text.isNotEmpty && phoneController.text.length >= 10;
    final addressValid =
        addressController.text.isNotEmpty &&
        addressController.text.length >= 10;

    if (!phoneValid) {
      debugPrint('❌ Phone validation failed: ${phoneController.text}');
    }
    if (!addressValid) {
      debugPrint('❌ Address validation failed: ${addressController.text}');
    }

    return phoneValid && addressValid;
  }

  // ✅ NEW: Helper method to get current customer info for display
  Future<String> getCurrentCustomerInfo() async {
    final customerData = await loadUserData();
    return '''
Customer: ${customerData?['customerName'] ?? 'Unknown'}
Email: ${customerData?['customerEmail'] ?? 'Not provided'}
Phone: ${phoneController.text.isNotEmpty ? phoneController.text : 'Not provided'}
Address: ${addressController.text.isNotEmpty ? addressController.text : 'Not provided'}
''';
  }

  // 🔹 Dispose
  void dispose() {
    phoneController.dispose();
    addressController.dispose();
    instructionsController.dispose();
    _razorpay.clear();
  }
}
