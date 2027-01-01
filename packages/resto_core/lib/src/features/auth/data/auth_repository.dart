import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/app_error.dart';
import '../domain/auth_user.dart';

abstract interface class AuthRepository {
  Future<void> requestOtp(String phone);
  Future<({String token, AuthUser user})> verifyOtp(String phone, String code);
  Future<AuthUser> me();
  Future<void> logout();
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => ApiAuthRepository(ref.watch(apiClientProvider)),
);

class ApiAuthRepository implements AuthRepository {
  const ApiAuthRepository(this.api);
  final ApiClient api;
  @override
  Future<void> requestOtp(String phone) async {
    await api.request(
      'auth/otp/request',
      method: 'POST',
      data: {'phone': phone},
      authenticated: false,
      expectedStatus: 204,
    );
  }

  @override
  Future<({String token, AuthUser user})> verifyOtp(
    String phone,
    String code,
  ) async {
    final body = await api.request(
      'auth/otp/verify',
      method: 'POST',
      data: {'phone': phone, 'code': code},
      authenticated: false,
      expectedStatus: 200,
    );
    // AuthToken is NOT wrapped in data in OpenAPI v0.
    if (body is! Map) throw const AppError('invalid_response');
    final token = body['token'];
    final user = AuthUser.fromJson(body['user']);
    // Keep the bearer opaque, but never persist an unusable header or a
    // response for a different challenge identity.
    if (token is! String ||
        token.isEmpty ||
        RegExp(r'[^\x21-\x7e]').hasMatch(token) ||
        user.phone != phone) {
      throw const AppError('invalid_response');
    }
    return (token: token, user: user);
  }

  @override
  Future<AuthUser> me() async {
    final body = await api.request('me', expectedStatus: 200);
    if (body is! Map) throw const AppError('invalid_response');
    return AuthUser.fromJson(body['data']);
  }

  @override
  Future<void> logout() async {
    await api.request('auth/logout', method: 'POST', expectedStatus: 204);
  }
}
