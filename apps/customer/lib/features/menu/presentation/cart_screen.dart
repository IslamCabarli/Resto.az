import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../domain/cart.dart';
import 'cart_controller.dart';
import 'cart_widgets.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cart = ref.watch(cartProvider);
    final lines = cart.lines.values.toList();
    final inset = MediaQuery.sizeOf(context).width < 360
        ? 16.0
        : AppTheme.margin;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.cart),
        actions: [
          IconButton(
            tooltip: l.scanTable,
            onPressed: () => context.pushNamed('scan'),
            icon: const Icon(AppTheme.scanIcon),
          ),
        ],
      ),
      bottomNavigationBar: lines.isEmpty
          ? null
          : SafeArea(
              top: false,
              minimum: EdgeInsets.symmetric(horizontal: inset, vertical: 16),
              child: FilledButton(
                key: const ValueKey('checkout'),
                onPressed: () =>
                    context.pushNamed(cart.table == null ? 'scan' : 'checkout'),
                child: Text(cart.table == null ? l.scanTable : l.checkout),
              ),
            ),
      body: SafeArea(
        child: lines.isEmpty
            ? Center(child: Text(l.cartEmpty))
            : ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: inset, vertical: 16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: lines.length + 2,
                separatorBuilder: (_, _) => const SizedBox(height: 18),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return DiningContext(cart.restaurantId!, cart.table);
                  }
                  if (index > lines.length) return _Estimate(cart);
                  final line = lines[index - 1];
                  return _LineEditor(
                    key: ValueKey(line.item.id),
                    line: line,
                    table: cart.table,
                  );
                },
              ),
      ),
    );
  }
}

class _LineEditor extends ConsumerWidget {
  const _LineEditor({super.key, required this.line, required this.table});
  final CartLine line;
  final MenuTable? table;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final item = line.item;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(item.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${previewMoney(context, item.unitMinor)} × ${line.quantity}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                QuantityControls(item, table),
              ],
            ),
            const SizedBox(height: 18),
            TextFormField(
              key: ValueKey('note-${item.id}'),
              initialValue: line.note,
              maxLines: 3,
              minLines: 1,
              decoration: InputDecoration(
                labelText: l.dishNote,
                hintText: l.dishNoteHint,
              ),
              onChanged: (text) =>
                  ref.read(cartProvider.notifier).note(item.id, text),
            ),
          ],
        ),
      ),
    );
  }
}

class _Estimate extends StatelessWidget {
  const _Estimate(this.cart);
  final Cart cart;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget amount(String label, int value, {bool strong = false}) {
      final style = strong
          ? Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: Theme.of(context).colorScheme.primary)
          : Theme.of(context).textTheme.bodyLarge;
      return Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        children: [
          Text(label, style: style),
          Text(previewMoney(context, value), style: style),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        amount(l.cartSubtotal, cart.subtotalMinor),
        amount(l.cartDiscount, -cart.discountMinor),
        const Divider(height: 24),
        amount(l.cartEstimate, cart.totalMinor, strong: true),
        const SizedBox(height: 12),
        Text(l.previewNotice),
      ],
    );
  }
}
