// lib/model/owner_details_model.dart
class OwnerDetails {
  final String name;
  final String phone;
  final String email;
  final String shopName;
  final String shopAddress;
  final String ownerImage;
  final String businessHours;
  final String whatsapp;

  OwnerDetails({
    required this.name,
    required this.phone,
    required this.email,
    required this.shopName,
    required this.shopAddress,
    required this.ownerImage,
    required this.businessHours,
    required this.whatsapp,
  });

  factory OwnerDetails.fromMap(
    Map<String, dynamic> data,
    String shopName,
    String shopAddress,
  ) {
    return OwnerDetails(
      name: data['ownerName'] ?? data['name'] ?? shopName,
      phone: data['ownerPhone'] ?? data['phone'] ?? '',
      email: data['ownerEmail'] ?? data['email'] ?? '',
      shopName: shopName,
      shopAddress: shopAddress,
      ownerImage: data['ownerImage'] ?? '',
      businessHours: data['businessHours'] ?? 'Mon-Sun 9AM-9PM',
      whatsapp: data['whatsappNumber'] ?? data['ownerPhone'] ?? '',
    );
  }

  bool get hasPhone => phone.isNotEmpty;
  bool get hasEmail => email.isNotEmpty;
  bool get hasWhatsApp => whatsapp.isNotEmpty;
  bool get hasOwnerImage => ownerImage.isNotEmpty;
}
