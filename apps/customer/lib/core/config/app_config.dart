import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig(String baseUrl) {
    final uri = Uri.tryParse(baseUrl.trim());
    if (uri == null ||
        !uri.hasAuthority ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !['http', 'https'].contains(uri.scheme)) {
      throw ArgumentError('API_BASE_URL must be an absolute HTTP(S) URL');
    }
    if (kReleaseMode && uri.scheme != 'https') {
      throw ArgumentError('Release builds require HTTPS');
    }
    apiBaseUrl = '${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}/';
  }

  factory AppConfig.fromEnvironment() => AppConfig(
    const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://10.0.2.2:4010/api/v1',
    ),
  );

  late final String apiBaseUrl;
}
