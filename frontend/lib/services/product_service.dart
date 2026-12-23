import '../models/product.dart';
import 'api_client.dart';

/// Product catalogue calls: `GET /products[?category=]`.
class ProductService {
  ProductService(this._client);

  final ApiClient _client;

  Future<List<Product>> fetchProducts({String? category}) async {
    final res = await _client.dio.get(
      '/products',
      queryParameters: {
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );

    final list = res.data['products'] as List<dynamic>? ?? const [];
    return list
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
