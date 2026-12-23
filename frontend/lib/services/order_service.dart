import '../models/basket_item.dart';
import '../models/order.dart';
import 'api_client.dart';

/// Order calls: `POST /orders` and `GET /orders`.
class OrderService {
  OrderService(this._client);

  final ApiClient _client;

  /// Places an order. The server recomputes prices from the database,
  /// so only product ids and quantities are sent.
  Future<Order> placeOrder({
    required List<BasketItem> items,
    String? phone,
    String? address,
  }) async {
    final res = await _client.dio.post(
      '/orders',
      data: {
        'items': [
          for (final item in items)
            {'product_id': item.product.id, 'qty': item.qty},
        ],
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (address != null && address.isNotEmpty) 'address': address,
      },
    );
    return Order.fromJson(res.data['order'] as Map<String, dynamic>);
  }

  Future<List<Order>> fetchOrders() async {
    final res = await _client.dio.get('/orders');
    final list = res.data['orders'] as List<dynamic>? ?? const [];
    return list.map((e) => Order.fromJson(e as Map<String, dynamic>)).toList();
  }
}
