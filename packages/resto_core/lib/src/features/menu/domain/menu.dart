import '../../../core/api/app_error.dart';
import '../../restaurants/domain/restaurant.dart';

Never _invalid() => throw const AppError('invalid_response');
String _name(Object? value) => optionalText(value) ?? _invalid();

class MenuDish {
  const MenuDish._(
    this.restaurantId,
    this.id,
    this.name,
    this.description,
    this.priceMinor,
    this.discountPercent,
    this.discountedMinor,
    this.imageUrl,
    this.available,
  );
  final int restaurantId, id, priceMinor;
  final int? discountPercent, discountedMinor;
  final String name;
  final String? description, imageUrl;
  final bool available;
  int get unitMinor => discountedMinor ?? priceMinor;

  factory MenuDish.fromJson(int restaurantId, Object? value) {
    final j = jsonObject(value);
    final price = jsonInt(j['price_minor']);
    final available = j['is_available'];
    if (restaurantId <= 0 || price > 0x7fffffff || available is! bool) {
      _invalid();
    }
    final percent = j['discount_percent'] == null
        ? null
        : jsonInt(j['discount_percent'], minimum: 1);
    final discounted = j['discounted_price_minor'] == null
        ? null
        : jsonInt(j['discounted_price_minor']);
    // Reject inconsistent price pairs. Use the returned unit amount, not a
    // locally chosen promotion, for the non-binding preview.
    if (percent == null
        ? discounted != null
        : percent > 90 || discounted != (price * (100 - percent) + 50) ~/ 100) {
      _invalid();
    }
    return MenuDish._(
      restaurantId,
      jsonInt(j['id'], minimum: 1),
      _name(j['name']),
      optionalText(j['description']),
      price,
      percent,
      discounted,
      optionalText(j['image_url']),
      available,
    );
  }
}

class MenuCategory {
  const MenuCategory._(this.id, this.name, this.items);
  final int id;
  final String name;
  final List<MenuDish> items;

  static List<MenuCategory> parse(int restaurantId, Object? response) {
    final data = jsonObject(response)['data'];
    if (data is! List) _invalid();
    final categories = <MenuCategory>[];
    final categoryIds = <int>{};
    final itemIds = <int>{};
    for (final entry in data) {
      final j = jsonObject(entry);
      final id = jsonInt(j['id'], minimum: 1);
      final items = j['items'];
      if (!categoryIds.add(id) || items is! List) _invalid();
      final dishes = <MenuDish>[];
      for (final raw in items) {
        final dish = MenuDish.fromJson(restaurantId, raw);
        if (!itemIds.add(dish.id)) _invalid();
        dishes.add(dish);
      }
      categories.add(
        MenuCategory._(id, _name(j['name']), List.unmodifiable(dishes)),
      );
    }
    return List.unmodifiable(categories);
  }
}
