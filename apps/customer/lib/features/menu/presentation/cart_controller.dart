import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resto_core/resto_core.dart';

import '../domain/cart.dart';

final cartProvider = NotifierProvider<CartController, Cart>(CartController.new);
final tableProvider = NotifierProvider<TableController, MenuTable?>(
  TableController.new,
);

class CartController extends Notifier<Cart> {
  @override
  Cart build() => const Cart.empty();
  void add(MenuDish dish, MenuTable? table) => state = state.add(dish, table);
  void decrement(int id) => state = state.decrement(id);
  void note(int id, String note) => state = state.withNote(id, note);
  void clear() => state = const Cart.empty();
  void bind(MenuTable table) => state = state.bind(table);
}

class TableController extends Notifier<MenuTable?> {
  @override
  MenuTable? build() => null;
  // Scanner must obtain confirmation before discarding a conflicting cart.
  bool select(MenuTable table) {
    if (table.id <= 0 ||
        table.restaurantId <= 0 ||
        !ref.read(cartProvider).accepts(table.restaurantId, table)) {
      return false;
    }
    ref.read(cartProvider.notifier).bind(table);
    state = table;
    return true;
  }
}
