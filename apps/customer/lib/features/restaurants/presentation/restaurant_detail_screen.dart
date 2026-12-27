import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../data/restaurant_links.dart';
import 'restaurant_detail_providers.dart';
import 'restaurant_filters_sheet.dart';
import 'restaurant_image.dart';

class RestaurantDetailScreen extends ConsumerStatefulWidget {
  const RestaurantDetailScreen({super.key, required this.id});
  final int id;
  @override
  ConsumerState<RestaurantDetailScreen> createState() =>
      _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState
    extends ConsumerState<RestaurantDetailScreen> {
  bool _launching = false;
  Future<void> _open(Future<bool> Function(RestaurantLinks) action) async {
    if (_launching) return;
    setState(() => _launching = true);
    final success = await action(ref.read(restaurantLinksProvider));
    if (!mounted) return;
    setState(() => _launching = false);
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).linkUnavailable)),
      );
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(restaurantDetailProvider(widget.id));
    ref.invalidate(restaurantReviewsProvider(widget.id));
    try {
      await ref.read(restaurantDetailProvider(widget.id).future);
    } catch (_) {
      /* Shown inline. */
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final result = ref.watch(restaurantDetailProvider(widget.id));
    return Scaffold(
      appBar: AppBar(title: Text(l.restaurant)),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: result.when(
            skipLoadingOnRefresh: false,
            skipLoadingOnReload: false,
            loading: () => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.all(64),
                  child: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: l.loadingRestaurant,
                    ),
                  ),
                ),
              ],
            ),
            error: (error, _) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 48),
                const Icon(Icons.restaurant_outlined, size: 56),
                const SizedBox(height: 16),
                Text(
                  error is AppError && error.status == 404
                      ? l.restaurantNotFound
                      : errorMessage(l, error),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: _refresh, child: Text(l.retry)),
                TextButton(
                  onPressed: () => context.goNamed('restaurants'),
                  child: Text(l.backHome),
                ),
              ],
            ),
            data: (r) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.margin,
                  ),
                  child: ClipRRect(
                    borderRadius: AppTheme.cardRadius,
                    child: RestaurantImage(url: r.imageUrl, height: 200),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppTheme.margin),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.name ?? l.restaurant,
                        key: const ValueKey('restaurant-name'),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          if (r.rating != null)
                            Text(
                              l.restaurantRating(
                                NumberFormat('0.0', locale).format(r.rating!),
                              ),
                            ),
                          if (r.reviewsCount != null)
                            Text(l.reviewCount(r.reviewsCount!)),
                          if (r.hasDiscounts)
                            Text(
                              l.hasDiscount,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                        ],
                      ),
                      if (r.cuisines.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              for (final c in r.cuisines)
                                Chip(label: Text(cuisineLabel(l, c))),
                            ],
                          ),
                        ),
                      const SizedBox(height: 12),
                      Text(
                        r.averageMinor == null
                            ? l.priceUnavailable
                            : l.perPerson(
                                formatMoney(r.averageMinor!, locale: locale),
                              ),
                      ),
                      if (r.description != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Text(r.description!),
                        ),
                      const SizedBox(height: 20),
                      Text(
                        l.address,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      SelectableText(r.address ?? l.addressUnavailable),
                      const SizedBox(height: 16),
                      Text(
                        l.phoneLabel,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      SelectableText(r.phone ?? l.phoneUnavailable),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const ValueKey('call-restaurant'),
                        onPressed:
                            _launching || restaurantPhoneUri(r.phone) == null
                            ? null
                            : () => _open((links) => links.phone(r.phone)),
                        icon: const Icon(Icons.phone_outlined),
                        label: Text(l.callRestaurant),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        l.directions,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            key: const ValueKey('google-maps'),
                            icon: const Icon(Icons.directions_outlined),
                            label: Text(l.googleMaps),
                            onPressed: _launching || r.coordinates == null
                                ? null
                                : () => _open(
                                    (links) => links.directions(
                                      DirectionsApp.googleMaps,
                                      r.coordinates!,
                                    ),
                                  ),
                          ),
                          OutlinedButton.icon(
                            key: const ValueKey('waze'),
                            icon: const Icon(Icons.navigation_outlined),
                            label: Text(l.waze),
                            onPressed: _launching || r.coordinates == null
                                ? null
                                : () => _open(
                                    (links) => links.directions(
                                      DirectionsApp.waze,
                                      r.coordinates!,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                      if (r.coordinates == null) Text(l.coordinatesUnavailable),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const ValueKey('view-menu'),
                          onPressed: () => context.pushNamed(
                            'menu',
                            pathParameters: {'id': r.id.toString()},
                          ),
                          icon: const Icon(Icons.restaurant_menu),
                          label: Text(l.viewMenu),
                        ),
                      ),
                      const SizedBox(height: 28),
                      _Reviews(id: r.id),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Reviews extends ConsumerWidget {
  const _Reviews({required this.id});
  final int id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final reviews = ref.watch(restaurantReviewsProvider(id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.recentReviews, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        reviews.when(
          skipLoadingOnRefresh: false,
          skipLoadingOnReload: false,
          loading: () =>
              LinearProgressIndicator(semanticsLabel: l.loadingReviews),
          error: (error, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(errorMessage(l, error)),
              TextButton(
                onPressed: () => ref.invalidate(restaurantReviewsProvider(id)),
                child: Text(l.retryReviews),
              ),
            ],
          ),
          data: (items) => items.isEmpty
              ? Text(l.noReviews)
              : Column(
                  children: [
                    for (final review in items)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      review.userName ?? l.guestName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                  ),
                                  Text(
                                    l.restaurantRating(
                                      review.rating.toString(),
                                    ),
                                  ),
                                ],
                              ),
                              if (review.createdAt != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    DateFormat.yMMMd(
                                      Localizations.localeOf(context)
                                          .languageCode,
                                    ).format(review.createdAt!.toLocal()),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ),
                              if (review.text != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(review.text!),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
