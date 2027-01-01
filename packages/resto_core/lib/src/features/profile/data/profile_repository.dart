import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/app_error.dart';
import '../../auth/domain/auth_user.dart';
import '../../restaurants/domain/restaurant.dart';
import '../domain/loyalty.dart';

final profileRepositoryProvider = Provider(
  (ref) => ProfileRepository(ref.watch(apiClientProvider)),
);

class ProfileRepository {
  const ProfileRepository(this.api);
  final ApiClient api;
  Future<AuthUser> update(int owner, {String? name, String? locale}) async {
    final trimmed = name?.trim();
    if ((trimmed == null && locale == null) ||
        (trimmed != null && (trimmed.isEmpty || trimmed.runes.length > 255)) ||
        (locale != null && !const {'az', 'en', 'ru'}.contains(locale))) {
      throw const AppError('validation_failed', status: 422);
    }
    final body = jsonObject(
      await api.request(
        'me',
        method: 'PATCH',
        expectedStatus: 200,
        data: {'name': ?trimmed, 'locale': ?locale},
      ),
    );
    final user = AuthUser.fromJson(body['data']);
    if (user.id != owner) throw const AppError('invalid_response');
    return user;
  }

  Future<void> deleteAccount() async {
    await api.request('me', method: 'DELETE', expectedStatus: 204);
  }

  Future<Loyalty> loyalty(CancelToken cancel) async {
    final body = jsonObject(
      await api.request('me/loyalty', cancelToken: cancel),
    );
    return Loyalty.fromJson(body['data']);
  }
}
