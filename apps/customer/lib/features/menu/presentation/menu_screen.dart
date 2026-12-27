import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../restaurants/presentation/restaurant_image.dart';
import '../data/menu_repository.dart';
import 'cart_controller.dart';
import 'cart_widgets.dart';

class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key, required this.id});
  final int id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final menu = ref.watch(menuProvider(id));
    final table = ref.watch(tableProvider);
    final cart = ref.watch(cartProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.menu),
        actions: [
          IconButton(
            tooltip: l.scanTable,
            icon: const Icon(AppTheme.scanIcon),
            onPressed: () => context.pushNamed('scan'),
          ),
          IconButton(
            tooltip: l.cart,
            icon: const Icon(AppTheme.cartIcon),
            onPressed: () => context.pushNamed('cart'),
          ),
        ],
      ),
      body: SafeArea(
        child: menu.when(
          skipLoadingOnRefresh: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    error is AppError && error.status == 404
                        ? l.restaurantNotFound
                        : errorMessage(l, error),
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(menuProvider(id)),
                    child: Text(l.retry),
                  ),
                ],
              ),
            ),
          ),
          data: (categories) => RefreshIndicator(
            onRefresh: () async {
              try {
                ref.invalidate(menuProvider(id));
                await ref.read(menuProvider(id).future);
              } catch (_) {
                /* Rendered by the error branch. */
              }
            },
            child: _CategoryView(
              key: ValueKey(id),
              restaurantId: id,
              table: table?.restaurantId == id ? table : null,
              categories: categories,
            ),
          ),
        ),
      ),
      bottomNavigationBar: cart.lines.isEmpty || cart.restaurantId != id
          ? null
          : SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(
                AppTheme.margin,
                8,
                AppTheme.margin,
                16,
              ),
              child: FilledButton(
                key: const ValueKey('open-cart'),
                onPressed: () => context.pushNamed('cart'),
                child: Wrap(
                  spacing: 24,
                  alignment: WrapAlignment.center,
                  children: [
                    Text(l.cartCount(cart.count)),
                    Text(previewMoney(context, cart.totalMinor)),
                  ],
                ),
              ),
            ),
    );
  }
}

class _CategoryView extends StatefulWidget {
  const _CategoryView({
    super.key,
    required this.restaurantId,
    required this.table,
    required this.categories,
  });
  final int restaurantId;
  final MenuTable? table;
  final List<MenuCategory> categories;
  @override
  State<_CategoryView> createState() => _CategoryViewState();
}

class _CategoryViewState extends State<_CategoryView> {
  int? selectedId;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final categories = widget.categories;
    final active =
        categories.where((c) => c.id == selectedId).firstOrNull ??
        categories.firstOrNull;
    final dishes = active?.items ?? const <MenuDish>[];
    return ListView.separated(
      key: const ValueKey('menu-items'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.margin,
        vertical: 16,
      ),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: dishes.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        if (index != 0) {
          return _DishCard(
            dishes[index - 1],
            widget.table,
            key: ValueKey('dish-${dishes[index - 1].id}'),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DiningContext(widget.restaurantId, widget.table),
            const SizedBox(height: 12),
            if (active != null) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final c in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: ValueKey('category-${c.id}'),
                          label: Text(c.name),
                          selected: c.id == active.id,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => selectedId = c.id),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                active.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ],
            if (dishes.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(active == null ? l.menuEmpty : l.categoryEmpty),
              ),
          ],
        );
      },
    );
  }
}

class _DishCard extends StatelessWidget {
  const _DishCard(this.dish, this.table, {super.key});
  final MenuDish dish;
  final MenuTable? table;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (dish.imageUrl != null)
            ExcludeSemantics(
              child: RestaurantImage(url: dish.imageUrl, height: 144),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dish.name, style: theme.textTheme.titleLarge),
                if (dish.description != null) ...[
                  const SizedBox(height: 6),
                  Text(dish.description!),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 16,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (dish.discountPercent != null)
                            Wrap(
                              spacing: 8,
                              children: [
                                Text(
                                  previewMoney(context, dish.priceMinor),
                                  style: const TextStyle(
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                                Text(
                                  '−${dish.discountPercent}%',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          Text(
                            previewMoney(context, dish.unitMinor),
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      if (dish.available)
                        QuantityControls(dish, table)
                      else
                        Text(l.dishUnavailable),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
