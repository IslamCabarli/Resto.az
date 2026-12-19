import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/utils/money.dart';
import '../../restaurants/presentation/restaurant_detail_providers.dart';
import '../domain/cart.dart';
import '../domain/menu.dart';
import 'cart_controller.dart';

String previewMoney(BuildContext context, int minor) =>
    formatMoney(minor, locale: Localizations.localeOf(context).languageCode);

class DiningContext extends ConsumerWidget {
  const DiningContext(this.restaurantId, this.table, {super.key});
  final int restaurantId;
  final MenuTable? table;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final name = ref
        .watch(restaurantDetailProvider(restaurantId))
        .asData
        ?.value
        .name;
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
            child: Text(
              table == null ? l.unboundCart : l.tableNumber(table!.number),
              style: TextStyle(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Text(
          name ?? l.restaurantNumber(restaurantId),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
  }
}

Future<bool> confirmCartChange(BuildContext context) async {
  final l = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(l.changeCart),
          content: Text(l.changeCartBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.keepCart),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.replaceCart),
            ),
          ],
        ),
      ) ??
      false;
}

class QuantityControls extends ConsumerWidget {
  const QuantityControls(this.dish, this.table, {super.key});
  final MenuDish dish;
  final MenuTable? table;

  Future<void> _increase(BuildContext context, WidgetRef ref) async {
    final current = ref.read(cartProvider);
    if (!current.accepts(dish.restaurantId, table)) {
      final confirmed = await confirmCartChange(context);
      if (!confirmed ||
          !context.mounted ||
          !identical(current, ref.read(cartProvider))) {
        return;
      }
      ref.read(cartProvider.notifier).clear();
    }
    ref.read(cartProvider.notifier).add(dish, table);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cart = ref.watch(cartProvider);
    final qty = cart.accepts(dish.restaurantId, table)
        ? cart.lines[dish.id]?.quantity ?? 0
        : 0;
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          IconButton(
            key: ValueKey('minus-${dish.id}'),
            tooltip: l.decreaseDish(dish.name),
            onPressed: qty == 0
                ? null
                : () => ref.read(cartProvider.notifier).decrement(dish.id),
            icon: const Icon(Icons.remove),
          ),
          Text('$qty', style: Theme.of(context).textTheme.titleMedium),
          IconButton(
            key: ValueKey('plus-${dish.id}'),
            tooltip: l.increaseDish(dish.name),
            onPressed: dish.available ? () => _increase(context, ref) : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}
