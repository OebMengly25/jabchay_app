import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../models/order.dart';
import 'service_providers.dart';

/// Order history (`GET /orders`), newest first.
final ordersProvider = FutureProvider<List<Order>>((ref) {
  // Re-fetch whenever the signed-in user changes
  return ref.watch(orderServiceProvider).fetchOrders();
});

/// The order that was just placed — shown on the confirmation screen.
final lastOrderProvider = StateProvider<Order?>((ref) => null);
