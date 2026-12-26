import 'package:resto_core/resto_core.dart';

/// Accept either decimal separator. Never round or parse money through double.
int? parseMenuPrice(String input) {
  final parts = RegExp(r'^([0-9]{1,8})(?:[.,]([0-9]{1,2}))?$')
      .firstMatch(input.trim());
  if (parts == null) return null;
  final cents =
      int.parse(parts[1]!) * 100 + int.parse((parts[2] ?? '').padRight(2, '0'));
  return cents > 0 && cents <= 0x7fffffff ? cents : null;
}

Never _bad() => throw const AppError('invalid_response');
Map<String, String> _translations(Object? value, {bool name = false}) {
  final map = jsonObject(value);
  if (name && !map.containsKey('az')) _bad();
  final result = <String, String>{};
  for (final e in map.entries) {
    final text = e.value;
    if (!LocaleController.supported.contains(e.key) ||
        text is! String ||
        name && text.trim().isEmpty) {
      _bad();
    }
    result[e.key] = text;
  }
  return Map.unmodifiable(result);
}

class StaffItem {
  const StaffItem._(
    this.category,
    this.version,
    this.dish,
    this.names,
    this.descriptions,
    this.archived,
  );
  final int category, version;
  final MenuDish dish;
  final Map<String, String> names, descriptions;
  final bool archived;
  int get id => dish.id;
  String label(String locale) => names[locale] ?? names['az']!;

  factory StaffItem.parse(int venue, int category, Object? raw) {
    final data = jsonObject(raw);
    final names = _translations(data['name'], name: true);
    final descriptions = _translations(data['description']);
    final archived = data['is_archived'];
    if (archived is! bool ||
        jsonInt(data['category_id']) != category ||
        !descriptions.keys.every(names.containsKey) ||
        !data.containsKey('discount_percent') ||
        !data.containsKey('discounted_price_minor')) {
      _bad();
    }
    final dish = MenuDish.fromJson(venue, {
      ...data,
      'name': names['az'],
      'description': descriptions['az'],
    });
    if (archived && dish.available) _bad();
    return StaffItem._(
      category,
      jsonInt(data['version'], minimum: 1),
      dish,
      names,
      descriptions,
      archived,
    );
  }
}

typedef StaffCategory = ({int id, String name, List<StaffItem> items});

class StaffMenu {
  const StaffMenu._(this.canEdit, this.categories);
  final bool canEdit;
  final List<StaffCategory> categories;

  factory StaffMenu.parse(int venue, Object? response) {
    final data = jsonObject(jsonObject(response)['data']);
    if (jsonInt(data['restaurant_id'], minimum: 1) != venue) _bad();
    final canEdit = switch (data['role']) {
      'owner' || 'manager' => true,
      'kitchen' => false,
      _ => _bad(),
    };
    final rows = data['categories'];
    if (rows is! List) _bad();
    final ids = <int>{}, seen = <int>{};
    final categories = <StaffCategory>[];
    for (final raw in rows) {
      final row = jsonObject(raw);
      final id = jsonInt(row['id'], minimum: 1);
      final items = row['items'];
      if (!ids.add(id) || items is! List) _bad();
      final parsed = <StaffItem>[];
      for (final value in items) {
        final item = StaffItem.parse(venue, id, value);
        if (!seen.add(item.id)) _bad();
        parsed.add(item);
      }
      categories.add((
        id: id,
        name: optionalText(row['name']) ?? _bad(),
        items: List<StaffItem>.unmodifiable(parsed),
      ));
    }
    return StaffMenu._(canEdit, List.unmodifiable(categories));
  }
}
