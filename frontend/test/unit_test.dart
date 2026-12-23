import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jabchay/core/validators.dart';
import 'package:jabchay/models/basket_item.dart';
import 'package:jabchay/models/product.dart';
import 'package:jabchay/providers/basket_provider.dart';
import 'package:jabchay/models/user.dart';

Product _product({String id = 'p1', String name = 'Ice Peach Tea', double price = 1.25}) =>
    Product(
      id: id,
      name: name,
      description: 'Refreshing, ice cold, Peaches Flavor',
      price: price,
      imageUrl: '',
      category: 'Drinks',
      isAvailable: true,
    );

void main() {
  group('Product', () {
    test('fromJson parses the API payload', () {
      final product = Product.fromJson({
        '_id': 'abc123',
        'name': 'Ice Strawberry Tea',
        'description': 'Natural, refreshing with strawberry bits',
        'price': 1.25,
        'image_url': 'https://example.com/x.jpg',
        'category': 'Drinks',
        'is_available': true,
      });

      expect(product.id, 'abc123');
      expect(product.name, 'Ice Strawberry Tea');
      expect(product.price, 1.25);
      expect(product.imageUrl, 'https://example.com/x.jpg');
      expect(product.isAvailable, isTrue);

      // Round-trip: toJson produces the same shape fromJson reads.
      final again = Product.fromJson(product.toJson());
      expect(again.id, product.id);
      expect(again.imageUrl, product.imageUrl);
    });
  });

  group('Basket', () {
    late ProviderContainer container;

    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    BasketNotifier basket() => container.read(basketProvider.notifier);

    test('starts empty', () {
      expect(container.read(basketProvider), isEmpty);
      expect(container.read(basketCountProvider), 0);
      expect(container.read(basketSubtotalProvider), 0.0);
    });

    test('adding the same product twice increments the quantity', () {
      basket().add(_product());
      basket().add(_product());

      final items = container.read(basketProvider);
      expect(items, hasLength(1));
      expect(items.first.qty, 2);
      expect(container.read(basketCountProvider), 2);
    });

    test('subtotal multiplies price by quantity', () {
      basket().add(_product(id: 'p1', price: 1.25));
      basket().add(_product(id: 'p2', name: 'Ice Strawberry Tea', price: 1.25));
      basket().setQty('p2', 1);

      expect(container.read(basketSubtotalProvider), 2.50);
    });

    test('the minus button removes an item at quantity 1', () {
      basket().add(_product());
      basket().decrement('p1');

      expect(container.read(basketProvider), isEmpty);
    });

    test('quantity is clamped between 1 and 50', () {
      basket().add(_product());
      basket().setQty('p1', 999);
      expect(container.read(basketProvider).first.qty, 50);

      basket().setQty('p1', 0);
      expect(container.read(basketProvider).first.qty, 1);
    });

    test('clear empties the basket', () {
      basket().add(_product());
      basket().clear();
      expect(container.read(basketProvider), isEmpty);
    });
  });

  group('AppUser', () {
    test('delivery details are complete only with phone AND address', () {
      const none = AppUser(id: '1', name: 'Leng', email: 'leng@example.com');
      expect(none.hasDeliveryDetails, isFalse);

      const phoneOnly = AppUser(
        id: '1',
        name: 'Leng',
        email: 'leng@example.com',
        phone: '+855 12 345 678',
      );
      expect(phoneOnly.hasDeliveryDetails, isFalse);

      const both = AppUser(
        id: '1',
        name: 'Leng',
        email: 'leng@example.com',
        phone: '+855 12 345 678',
        address: 'Street 12, Phnom Penh',
      );
      expect(both.hasDeliveryDetails, isTrue);
    });
  });

  group('BasketItem', () {
    test('lineTotal is price x qty', () {
      final item = BasketItem(product: _product(price: 1.25), qty: 3);
      expect(item.lineTotal, 3.75);
      expect(item.copyWith(qty: 2).qty, 2);
    });
  });

  group('Delivery validation', () {
    test('phone: required, 8-15 digits, spaces + - allowed', () {
      expect(phoneValidator(''), isNotNull, reason: 'required');
      expect(phoneValidator('1234567'), isNotNull, reason: '7 digits');
      expect(phoneValidator('12345678'), isNull, reason: '8 digits');
      expect(phoneValidator('+1 555-123-4567'), isNull, reason: 'allowed chars');
      expect(phoneValidator('1234567890123456'), isNotNull,
          reason: '16 digits');
      expect(phoneValidator('call me maybe'), isNotNull, reason: 'letters');
    });

    test('address: required, minimum 10 characters', () {
      expect(addressValidator(''), isNotNull);
      expect(addressValidator('short'), isNotNull);
      expect(addressValidator('12 Green Street'), isNull);
    });
  });
}
