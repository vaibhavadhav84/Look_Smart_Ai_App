class AppUser {
  final String uid;
  final String email;
  final String role;
  final String displayName; // for customer/admin
  final String phone; // for customer
  final String address; // for customer
  final String shop; // for storeowner
  final String area; // for storeowner
  final String photoUrl;

  AppUser({
    required this.uid,
    required this.email,
    required this.role,
    this.displayName = "",
    this.phone = "",
    this.address = "",
    this.shop = "",
    this.area = "",
    this.photoUrl = "",
  });

  // Create AppUser from Firestore document
  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      uid: map['uid'] ?? "",
      email: map['email'] ?? "",
      role: map['role'] ?? "",
      displayName: map['displayName'] ?? "",
      phone: map['phone'] ?? "",
      address: map['address'] ?? "",
      shop: map['shop'] ?? "",
      area: map['area'] ?? "",
      photoUrl: map['photoUrl'] ?? "",
    );
  }

  // Convert AppUser to Firestore-friendly map
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'role': role,
      'displayName': displayName,
      'phone': phone,
      'address': address,
      'shop': shop,
      'area': area,
      'photoUrl': photoUrl,
    };
  }
}
