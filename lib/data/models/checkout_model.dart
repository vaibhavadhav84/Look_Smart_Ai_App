import 'package:advisor_app/data/models/cart_item_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CheckoutModel {
  final String orderId;
  final String userId;
  final List<CartItem> items;
  final CheckoutPricing pricing;
  final CheckoutDelivery delivery;
  final CheckoutPayment payment;
  final String status;
  final DateTime orderDate;

  CheckoutModel({
    required this.orderId,
    required this.userId,
    required this.items,
    required this.pricing,
    required this.delivery,
    required this.payment,
    required this.status,
    required this.orderDate,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'orderId': orderId,
      'userId': userId,
      'items': items.map((item) => item.toFirestore()).toList(),
      'pricing': pricing.toMap(),
      'delivery': delivery.toMap(),
      'payment': payment.toMap(),
      'status': status,
      'orderDate': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

class CheckoutPricing {
  final double subtotal;
  final double deliveryFee;
  final double tax;
  final double discount;
  final double total;

  CheckoutPricing({
    required this.subtotal,
    required this.deliveryFee,
    required this.tax,
    required this.discount,
    required this.total,
  });

  Map<String, dynamic> toMap() {
    return {
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'tax': tax,
      'discount': discount,
      'total': total,
    };
  }
}

class CheckoutDelivery {
  final String address;
  final String phone;
  final String instructions;
  final String selectedAddress;
  final DateTime estimatedDelivery;

  CheckoutDelivery({
    required this.address,
    required this.phone,
    required this.instructions,
    required this.selectedAddress,
    required this.estimatedDelivery,
  });

  Map<String, dynamic> toMap() {
    return {
      'address': address,
      'phone': phone,
      'instructions': instructions,
      'selectedAddress': selectedAddress,
      'estimatedDelivery': estimatedDelivery.toIso8601String(),
    };
  }
}

class CheckoutPayment {
  final String method;
  final String status;
  final String? paymentId;
  final String? signature;

  CheckoutPayment({
    required this.method,
    required this.status,
    this.paymentId,
    this.signature,
  });

  Map<String, dynamic> toMap() {
    return {
      'method': method,
      'status': status,
      'paymentId': paymentId,
      'signature': signature,
    };
  }
}
