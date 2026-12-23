import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/basket_item.dart';
import '../models/product.dart';

/// The basket. Works without login — it is saved to shared_preferences
/// (localStorage on the web), so a refresh never loses it.
class BasketNotifier extends Notifier<List<BasketItem>> {
  static const _storageKey = 'jabchay_basket';

  /// True once the user changed the basket — then the stored copy
  /// must never overwrite newer local state.
  bool _touched = false;

  @override
  List<BasketItem> build() {
    _restore();
    return const [];
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || _touched || state.isNotEmpty) return;
      final list = jsonDecode(raw) as List<dynamic>;
      state = [
        for (final entry in list)
          if (entry is Map<String, dynamic>) BasketItem.fromJson(entry),
      ];
    } catch (_) {
      // Corrupt/missing storage — start with an empty basket.
    }
  }

  void _persist() {
    _touched = true;
    final snapshot = jsonEncode([for (final item in state) item.toJson()]);
    SharedPreferences.getInstance().then((prefs) {
      prefs.setString(_storageKey, snapshot);
    }).catchError((_) {});
  }

  /// Adds one of [product], or increments the quantity if already present.
  void add(Product product) {
    final index = state.indexWhere((i) => i.product.id == product.id);
    if (index == -1) {
      state = [...state, BasketItem(product: product, qty: 1)];
    } else {
      state = [
        for (var i = 0; i < state.length; i++)
          i == index ? state[i].copyWith(qty: state[i].qty + 1) : state[i],
      ];
    }
    _persist();
  }

  /// Sets a quantity (clamped to 1-50).
  void setQty(String productId, int qty) {
    final clamped = qty.clamp(1, 50);
    state = [
      for (final item in state)
        item.product.id == productId ? item.copyWith(qty: clamped) : item,
    ];
    _persist();
  }

  void increment(String productId) {
    final item = state.firstWhere(
      (i) => i.product.id == productId,
      orElse: () => const BasketItem(
        product: Product(
          id: '',
          name: '',
          description: '',
          price: 0,
          imageUrl: '',
          category: '',
          isAvailable: false,
        ),
        qty: 0,
      ),
    );
    if (item.product.id.isEmpty) return;
    setQty(productId, item.qty + 1);
  }

  /// The minus button never goes below 1 — remove the item instead.
  void decrement(String productId) {
    final index = state.indexWhere((i) => i.product.id == productId);
    if (index == -1) return;
    if (state[index].qty <= 1) {
      remove(productId);
    } else {
      setQty(productId, state[index].qty - 1);
    }
  }

  void remove(String productId) {
    state = state.where((i) => i.product.id != productId).toList();
    _persist();
  }

  void clear() {
    state = const [];
    _persist();
  }
}

final basketProvider =
    NotifierProvider<BasketNotifier, List<BasketItem>>(BasketNotifier.new);

/// Total number of items (sum of quantities) — shown on the nav badge.
final basketCountProvider = Provider<int>(
  (ref) => ref.watch(basketProvider).fold(0, (sum, item) => sum + item.qty),
);

/// Subtotal shown on the basket and checkout screens.
final basketSubtotalProvider = Provider<double>(
  (ref) => ref
      .watch(basketProvider)
      .fold(0, (sum, item) => sum + item.lineTotal),
);
