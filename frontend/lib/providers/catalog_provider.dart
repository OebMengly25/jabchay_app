import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../models/product.dart';
import 'service_providers.dart';

/// Category chips on Home. Default matches the Figma: "Drinks".
final selectedCategoryProvider = StateProvider<String>((ref) => 'Drinks');

/// Search bar text (filtered locally on top of the fetched list).
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Products for the selected category, straight from `GET /products`.
final productsProvider = FutureProvider<List<Product>>((ref) {
  final category = ref.watch(selectedCategoryProvider);
  return ref.watch(productServiceProvider).fetchProducts(category: category);
});

/// The list actually rendered on Home: category results + search text.
final filteredProductsProvider = Provider<List<Product>>((ref) {
  final products = ref.watch(productsProvider).value ?? const <Product>[];
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();

  if (query.isEmpty) return products;

  return products
      .where(
        (p) =>
            p.name.toLowerCase().contains(query) ||
            p.description.toLowerCase().contains(query),
      )
      .toList();
});
