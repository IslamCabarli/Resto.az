import 'package:customer/features/menu/domain/menu.dart';

const discountedJson = <String, dynamic>{
  'id': 31,
  'name': 'Qurzə dolması',
  'description': 'Mal əti',
  'price_minor': 1005,
  'discount_percent': 10,
  'discounted_price_minor': 905,
  'is_available': true,
};
const fullJson = <String, dynamic>{
  'id': 32,
  'name': 'Çay',
  'price_minor': 275,
  'discount_percent': null,
  'discounted_price_minor': null,
  'is_available': true,
};
List<MenuCategory> demoMenu(int id) => MenuCategory.parse(id, {
  'data': [
    {
      'id': 1,
      'name': 'Əsas yeməklər',
      'items': [
        discountedJson,
        {...fullJson, 'id': 33, 'name': 'Qutab', 'is_available': false},
      ],
    },
    {
      'id': 2,
      'name': 'Çay',
      'items': [fullJson],
    },
    {'id': 3, 'name': 'Fruit', 'items': <Object>[]},
  ],
});
