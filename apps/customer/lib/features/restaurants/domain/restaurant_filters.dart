import 'package:resto_core/resto_core.dart';

/// Money is parsed using integer qepik, never a floating-point slider or parse.
int? parseBudgetMinor(String text) {
  final normalized = text.trim().replaceAll(',', '.');
  if (normalized.isEmpty) return null;
  if (!RegExp(r'^[0-9]{1,7}(\.[0-9]{1,2})?$').hasMatch(normalized)) {
    throw const FormatException();
  }
  final parts = normalized.split('.');
  return int.parse(parts[0]) * 100 +
      (parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0')));
}

String budgetInput(int? minor) => minor == null
    ? ''
    : '${minor ~/ 100}.${(minor % 100).toString().padLeft(2, '0')}';

enum RestaurantSort { rating, priceAsc, priceDesc, distance }

extension RestaurantSortCode on RestaurantSort {
  String get code => switch (this) {
    RestaurantSort.rating => 'rating',
    RestaurantSort.priceAsc => 'price_asc',
    RestaurantSort.priceDesc => 'price_desc',
    RestaurantSort.distance => 'distance',
  };
}

class RestaurantFilters {
  const RestaurantFilters({
    this.query = '',
    this.minMinor,
    this.maxMinor,
    this.cuisine,
    this.discountOnly = false,
    this.sort = RestaurantSort.rating,
    this.location,
  });
  final String query;
  final int? minMinor, maxMinor;
  final String? cuisine;
  final bool discountOnly;
  final RestaurantSort sort;
  final Coordinates? location;
  bool get hasFilters =>
      minMinor != null || maxMinor != null || cuisine != null || discountOnly;

  Map<String, dynamic> parameters(int page) => {
    if (query.trim().isNotEmpty) 'q': query.trim(),
    if (minMinor != null) 'min_budget_minor': minMinor,
    if (maxMinor != null) 'max_budget_minor': maxMinor,
    if (cuisine != null) 'cuisine': cuisine,
    if (discountOnly) 'has_discount': true,
    if (location != null) ...{
      'lat': location!.latitude,
      'lng': location!.longitude,
    },
    'sort': sort == RestaurantSort.distance && location == null
        ? 'rating'
        : sort.code,
    'page': page,
    'per_page': 20,
  };

  RestaurantFilters withQuery(String value) => RestaurantFilters(
    query: value,
    minMinor: minMinor,
    maxMinor: maxMinor,
    cuisine: cuisine,
    discountOnly: discountOnly,
    sort: sort,
    location: location,
  );
  RestaurantFilters withLocation(
    Coordinates? value, {
    bool nearbyFirst = true,
  }) => RestaurantFilters(
    query: query,
    minMinor: minMinor,
    maxMinor: maxMinor,
    cuisine: cuisine,
    discountOnly: discountOnly,
    sort: value != null && nearbyFirst
        ? RestaurantSort.distance
        : value == null && sort == RestaurantSort.distance
        ? RestaurantSort.rating
        : sort,
    location: value,
  );
}
