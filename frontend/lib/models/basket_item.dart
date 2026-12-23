import 'product.dart';

/// One line in the basket: a product + how many.
class BasketItem {
  const BasketItem({required this.product, required this.qty});

  final Product product;
  final int qty;

  BasketItem copyWith({int? qty}) =>
      BasketItem(product: product, qty: qty ?? this.qty);

  double get lineTotal => product.price * qty;

  factory BasketItem.fromJson(Map<String, dynamic> json) => BasketItem(
        product: Product.fromJson(
          json['product'] as Map<String, dynamic>? ??
              (json['product_id'] is Map<String, dynamic>
                  ? json['product_id'] as Map<String, dynamic>
                  : <String, dynamic>{}),
        ),
        qty: (json['qty'] as num?)?.toInt() ?? 1,
      );

  Map<String, dynamic> toJson() => {
        'product': product.toJson(),
        'qty': qty,
      };
}
