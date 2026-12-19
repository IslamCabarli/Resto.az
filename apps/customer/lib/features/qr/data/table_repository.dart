import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/app_error.dart';
import '../../menu/domain/cart.dart';
import '../../restaurants/domain/restaurant.dart';
import '../domain/table_qr.dart';

final tableRepositoryProvider = Provider(
  (ref) => TableRepository(ref.watch(publicApiClientProvider)),
);

class TableRepository {
  const TableRepository(this._api);
  final ApiClient _api;
  Future<MenuTable> resolve(String token, CancelToken cancel) async {
    if (!TableQr.validToken(token)) throw const AppError('invalid_qr');
    final body = jsonObject(
      await _api.request(
        'tables/resolve',
        authenticated: false,
        queryParameters: {'token': token},
        cancelToken: cancel,
      ),
    );
    final data = jsonObject(body['data']);
    final restaurant = Restaurant.fromJson(data['restaurant']);
    final table = jsonObject(data['table']);
    final number = table['number'];
    if (number is! int) throw const AppError('invalid_response');
    // Store just the identifiers and display number. Never cache the token.
    return (
      restaurantId: restaurant.id,
      id: jsonInt(table['id'], minimum: 1),
      number: number,
    );
  }
}
