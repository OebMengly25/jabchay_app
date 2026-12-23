/// A product from `GET /products` (field names match the MongoDB documents).
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.isAvailable,
  });

  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  final bool isAvailable;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['_id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        description: json['description'] as String? ?? '',
        price: (json['price'] as num?)?.toDouble() ?? 0,
        imageUrl: json['image_url'] as String? ?? '',
        category: json['category'] as String? ?? 'Drinks',
        isAvailable: json['is_available'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        '_id': id,
        'name': name,
        'description': description,
        'price': price,
        'image_url': imageUrl,
        'category': category,
        'is_available': isAvailable,
      };
}
