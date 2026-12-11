import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/app_error.dart';
import '../domain/restaurant.dart';
import '../domain/restaurant_filters.dart';

abstract interface class RestaurantRepository {
  Future<RestaurantPage> list(
    RestaurantFilters filters,
    int page, {
    CancelToken? cancelToken,
  });
}

final restaurantRepositoryProvider = Provider<RestaurantRepository>(
  (ref) => ApiRestaurantRepository(ref.watch(publicApiClientProvider)),
);

class ApiRestaurantRepository implements RestaurantRepository {
  const ApiRestaurantRepository(this.api);
  final ApiClient api;
  @override
  Future<RestaurantPage> list(
    RestaurantFilters filters,
    int page, {
    CancelToken? cancelToken,
  }) async {
    final body = jsonObject(
      await api.request(
        'restaurants',
        authenticated: false,
        queryParameters: filters.parameters(page),
        cancelToken: cancelToken,
      ),
    );
    if (body['data'] is! List) throw const AppError('invalid_response');
    final meta = PageMeta.fromJson(body['meta']);
    // Static Prism examples may repeat page 1: never append endless duplicates.
    if (meta.page != page) throw const AppError('invalid_response');
    return RestaurantPage(
      List.unmodifiable((body['data'] as List).map(Restaurant.fromJson)),
      meta,
    );
  }
}
