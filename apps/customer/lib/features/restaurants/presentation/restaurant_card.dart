import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/utils/money.dart';
import '../domain/restaurant.dart';
import 'restaurant_image.dart';

class RestaurantCard extends StatelessWidget {
  const RestaurantCard({
    super.key,
    required this.restaurant,
    required this.showDistance,
  });
  final Restaurant restaurant;
  final bool showDistance;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = restaurant;
    final locale = Localizations.localeOf(context).languageCode;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('restaurant-${r.id}'),
        onTap: () => context.pushNamed(
          'restaurant',
          pathParameters: {'id': r.id.toString()},
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RestaurantImage(url: r.imageUrl, height: 156),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.name ?? l.restaurant,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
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
                      if (showDistance && r.distanceM != null)
                        Text(l.distanceMeters(r.distanceM!)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    r.averageMinor == null
                        ? l.priceUnavailable
                        : l.perPerson(
                            formatMoney(r.averageMinor!, locale: locale),
                          ),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (r.hasDiscounts)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Chip(
                        avatar: const Icon(
                          Icons.local_offer_outlined,
                          size: 18,
                        ),
                        label: Text(l.hasDiscount),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
