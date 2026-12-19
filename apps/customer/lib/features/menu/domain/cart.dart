import 'menu.dart';

/// Context from a resolved table, never a raw QR token. Null means browsing.
typedef MenuTable = ({int restaurantId, int id, int number});

class CartLine {
  const CartLine(this.item, this.quantity, this.note);
  final MenuDish item;
  final int quantity;
  final String note;
  int get totalMinor => item.unitMinor * quantity;
}

/// In-memory preview only. Server prices are authoritative at checkout.
class Cart {
  const Cart.empty() : restaurantId = null, table = null, lines = const {};
  Cart._(this.restaurantId, this.table, Map<int, CartLine> values)
    : lines = Map.unmodifiable(values);
  final int? restaurantId;
  final MenuTable? table;
  final Map<int, CartLine> lines;
  int get count => lines.values.fold(0, (sum, line) => sum + line.quantity);
  int get subtotalMinor => lines.values.fold(
    0,
    (sum, line) => sum + line.item.priceMinor * line.quantity,
  );
  int get totalMinor =>
      lines.values.fold(0, (sum, line) => sum + line.totalMinor);
  int get discountMinor => subtotalMinor - totalMinor;

  bool accepts(int restaurant, MenuTable? target) =>
      lines.isEmpty ||
      (restaurantId == restaurant &&
          (table == null || table?.id == target?.id));

  Cart add(MenuDish item, MenuTable? target) {
    if (!item.available ||
        !accepts(item.restaurantId, target) ||
        (target != null &&
            (target.restaurantId != item.restaurantId || target.id <= 0))) {
      return this;
    }
    final old = lines[item.id];
    final quantity = (old?.quantity ?? 0) + 1;
    final otherMinor =
        subtotalMinor - (old == null ? 0 : old.quantity * old.item.priceMinor);
    if (quantity <= 0 ||
        (item.priceMinor > 0 &&
            quantity > (0x7fffffffffffffff - otherMinor) ~/ item.priceMinor)) {
      return this;
    }
    return Cart._(item.restaurantId, target, {
      ...lines,
      item.id: CartLine(item, quantity, old?.note ?? ''),
    });
  }

  Cart bind(MenuTable target) {
    if (lines.isEmpty ||
        target.id <= 0 ||
        !accepts(target.restaurantId, target)) {
      return this;
    }
    return Cart._(restaurantId, target, lines);
  }

  Cart decrement(int id) {
    final line = lines[id];
    if (line == null) return this;
    final next = {...lines};
    if (line.quantity == 1) {
      next.remove(id);
    } else {
      next[id] = CartLine(line.item, line.quantity - 1, line.note);
    }
    return next.isEmpty
        ? const Cart.empty()
        : Cart._(restaurantId, table, next);
  }

  Cart withNote(int id, String note) {
    final line = lines[id];
    if (line == null) return this;
    return Cart._(restaurantId, table, {
      ...lines,
      id: CartLine(line.item, line.quantity, note),
    });
  }
}
