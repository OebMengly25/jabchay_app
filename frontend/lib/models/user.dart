/// The signed-in user (`GET /me`).
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone = '',
    this.address = '',
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final String address;

  /// Both delivery fields must be filled before an order can be placed.
  bool get hasDeliveryDetails => phone.trim().isNotEmpty && address.trim().isNotEmpty;

  AppUser copyWith({String? name, String? phone, String? address}) => AppUser(
        id: id,
        name: name ?? this.name,
        email: email,
        phone: phone ?? this.phone,
        address: address ?? this.address,
      );

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: (json['id'] ?? json['_id']) as String,
        name: json['name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        address: json['address'] as String? ?? '',
      );
}
