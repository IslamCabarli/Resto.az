import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/app_error.dart';
import '../domain/restaurant.dart';
import '../domain/review.dart';

abstract interface class RestaurantDetailRepository {
  Future<Restaurant> detail(int id, {CancelToken? cancelToken});
  Future<List<Review>> recentReviews(int id, {CancelToken? cancelToken});
}

final restaurantDetailRepositoryProvider = Provider<RestaurantDetailRepository>(
  (ref) => ApiRestaurantDetailRepository(ref.watch(publicApiClientProvider)),
);

class ApiRestaurantDetailRepository implements RestaurantDetailRepository {
  const ApiRestaurantDetailRepository(this.api);
  final ApiClient api;
  @override
  Future<Restaurant> detail(int id, {CancelToken? cancelToken}) async {
    if (id <= 0) throw const AppError('not_found', status: 404);
    final body = jsonObject(
      await api.request(
        'restaurants/$id',
        authenticated: false,
        cancelToken: cancelToken,
      ),
    );
    final restaurant = Restaurant.fromJson(body['data']);
    if (restaurant.id != id) throw const AppError('invalid_response');
    return restaurant;
  }

  @override
  Future<List<Review>> recentReviews(int id, {CancelToken? cancelToken}) async {
    if (id <= 0) throw const AppError('not_found', status: 404);
    final body = jsonObject(
      await api.request(
        'restaurants/$id/reviews',
        authenticated: false,
        queryParameters: {'page': 1},
        cancelToken: cancelToken,
      ),
    );
    if (body['data'] is! List) throw const AppError('invalid_response');
    final items = (body['data'] as List).map(Review.fromJson).toList();
    // v0 has no review sort parameter. Sort only the returned first page.
    items.sort(
      (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
    );
    return List.unmodifiable(items.take(5));
  }
}
