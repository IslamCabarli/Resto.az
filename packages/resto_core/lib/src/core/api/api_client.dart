import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../l10n/locale_controller.dart';
import '../storage/app_storage.dart';
import 'app_error.dart';

final configProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
);
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ref.read(configProvider).apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 15),
      headers: {'Accept': 'application/json'},
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        options.headers['Accept-Language'] = ref
            .read(localeProvider)
            .languageCode;
        try {
          if (options.extra['authenticated'] != false) {
            final token = await ref
                .read(storageProvider)
                .read(StorageKeys.token);
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        } catch (_) {
          handler.reject(
            DioException(
              requestOptions: options,
              error: const AppError('storage'),
            ),
          );
        }
      },
    ),
  );
  ref.onDispose(() => dio.close(force: true));
  return dio;
});
final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(dioProvider)),
);

// Discovery has its own Dio instance: never share auth interceptors, token
// storage, cookies or mutable options with the authenticated API client.
final publicDioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ref.read(configProvider).discoveryBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 15),
      headers: {'Accept': 'application/json'},
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        // Enforce public access even if a caller sets authenticated: true or
        // accidentally supplies credential headers through Dio's base options.
        options.headers.removeWhere(
          (name, _) => const {
            'authorization',
            'proxy-authorization',
            'cookie',
            'cookie2',
          }.contains(name.toLowerCase()),
        );
        options.extra['authenticated'] = false;
        options.headers['Accept-Language'] = ref
            .read(localeProvider)
            .languageCode;
        handler.next(options);
      },
    ),
  );
  ref.onDispose(() => dio.close(force: true));
  return dio;
});
final publicApiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(ref.watch(publicDioProvider)),
);

class ApiClient {
  const ApiClient(this.dio);
  final Dio dio;

  Future<dynamic> request(
    String path, {
    String method = 'GET',
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool authenticated = true,
    String? idempotencyKey,
    int? ifMatchVersion,
    int? expectedStatus,
  }) async {
    // Relative paths preserve /api/v1 in Dio's baseUrl.
    if (path.startsWith('/') || path.contains('://')) {
      throw ArgumentError('Use a relative contract path');
    }
    try {
      final response = await dio.request<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(
          method: method,
          // A strict status must belong to the requested endpoint, not a
          // redirect target that happens to return the same status.
          followRedirects: expectedStatus != null || method == 'DELETE'
              ? false
              : null,
          headers: {
            'Idempotency-Key': ?idempotencyKey,
            if (ifMatchVersion != null) 'If-Match': '"$ifMatchVersion"',
          },
          extra: {'authenticated': authenticated},
        ),
      );
      if (expectedStatus != null && response.statusCode != expectedStatus) {
        throw const AppError('invalid_response');
      }
      return response.data;
    } on DioException catch (error) {
      if (error.error is AppError) throw error.error!;
      throw AppError.fromDio(error);
    }
  }
}
