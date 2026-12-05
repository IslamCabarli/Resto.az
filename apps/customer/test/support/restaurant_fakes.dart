import 'dart:async';

import 'package:dio/dio.dart';
import 'package:customer/features/restaurants/data/restaurant_repository.dart';
import 'package:customer/features/restaurants/domain/restaurant.dart';
import 'package:customer/features/restaurants/domain/restaurant_filters.dart';

RestaurantPage restaurantPage({
  int page = 1,
  int total = 1,
  List<int> ids = const [1],
}) => RestaurantPage([
  for (final id in ids)
    Restaurant(
      id: id,
      name: 'Restaurant $id',
      averageMinor: 3500,
      rating: 4.6,
      reviewsCount: 128,
      hasDiscounts: true,
    ),
], PageMeta(page: page, perPage: 20, total: total));

class FakeRestaurants implements RestaurantRepository {
  FakeRestaurants([this.reply]);
  FutureOr<RestaurantPage> Function(RestaurantFilters, int)? reply;
  final calls =
      <({RestaurantFilters filters, int page, CancelToken? cancelToken})>[];
  @override
  Future<RestaurantPage> list(
    RestaurantFilters filters,
    int page, {
    CancelToken? cancelToken,
  }) async {
    calls.add((filters: filters, page: page, cancelToken: cancelToken));
    return reply == null
        ? restaurantPage(page: page)
        : await reply!(filters, page);
  }
}
