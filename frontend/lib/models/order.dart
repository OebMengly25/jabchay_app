/// One line of a placed order (field names match the MongoDB documents).
class OrderItem {
  const OrderItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.qty,
  });

  final String productId;
  final String name;
  final double price;
  final int qty;

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
        productId: json['product_id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        price: (json['price'] as num?)?.toDouble() ?? 0,
        qty: (json['qty'] as num?)?.toInt() ?? 1,
      );
}

/// An order returned by `POST /orders` and `GET /orders`.
class Order {
  const Order({
    required this.id,
    required this.userId,
    required this.items,
    required this.total,
    required this.phone,
    required this.address,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final List<OrderItem> items;
  final double total;
  final String phone;
  final String address;
  final String status;
  final DateTime createdAt;

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: (json['_id'] ?? json['id']) as String? ?? '',
        userId: json['user_id'] as String? ?? '',
        items: (json['items'] as List<dynamic>? ?? [])
            .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        total: (json['total'] as num?)?.toDouble() ?? 0,
        phone: json['phone'] as String? ?? '',
        address: json['address'] as String? ?? '',
        status: json['status'] as String? ?? 'pending',
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
            DateTime.now(),
      );
}
