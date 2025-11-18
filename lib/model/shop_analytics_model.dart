// lib/model/shop_analytics_model.dart
class ShopAnalytics {
  final int productsCount;
  final int followersCount;
  final int viewsCount;
  final String shopName;
  final String shopImage;
  final String shopLocation;

  ShopAnalytics({
    required this.productsCount,
    required this.followersCount,
    required this.viewsCount,
    required this.shopName,
    required this.shopImage,
    required this.shopLocation,
  });

  factory ShopAnalytics.fromMap(Map<String, dynamic> map) {
    return ShopAnalytics(
      productsCount: map['productsCount'] ?? 0,
      followersCount: map['followersCount'] ?? 0,
      viewsCount: map['viewsCount'] ?? 0,
      shopName: map['name'] ?? 'Shop Owner',
      shopImage: map['image'] ?? '',
      shopLocation: map['location'] ?? '',
    );
  }
}
