import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig(String baseUrl, {String? discoveryBaseUrl}) {
    apiBaseUrl = _normalizeUrl(baseUrl, 'API_BASE_URL');
    validateBuildMode(
      apiBaseUrl: apiBaseUrl,
      hasDiscoveryOverride: discoveryBaseUrl != null,
      isDebug: kDebugMode,
      isRelease: kReleaseMode,
    );
    this.discoveryBaseUrl = discoveryBaseUrl == null
        ? apiBaseUrl
        : _normalizeUrl(discoveryBaseUrl, 'DISCOVERY_API_BASE_URL');
  }

  // A pure guard is testable in the VM; it cannot construct a config that
  // bypasses the actual build constants used by the only runtime constructor.
  @visibleForTesting
  static void validateBuildMode({
    required String apiBaseUrl,
    required bool hasDiscoveryOverride,
    required bool isDebug,
    required bool isRelease,
  }) {
    if (isRelease && Uri.parse(apiBaseUrl).scheme != 'https') {
      throw ArgumentError('Release builds require HTTPS');
    }
    if (hasDiscoveryOverride && (!isDebug || isRelease)) {
      throw ArgumentError('DISCOVERY_API_BASE_URL is DEVELOPMENT-ONLY');
    }
  }

  factory AppConfig.fromEnvironment() {
    const discovery = String.fromEnvironment('DISCOVERY_API_BASE_URL');
    return AppConfig(
      const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://10.0.2.2:8000/api/v1',
      ),
      discoveryBaseUrl: discovery.isEmpty ? null : discovery,
    );
  }

  static String _normalizeUrl(String value, String name) {
    // Reject the original input, including surrounding whitespace and C0/C1
    // controls. Trimming first would silently accept a malformed configuration.
    if (RegExp(r'[\s\x00-\x1f\x7f-\x9f\\]').hasMatch(value)) {
      throw ArgumentError('$name must be an absolute HTTP(S) URL');
    }
    final uri = Uri.tryParse(value);
    try {
      if (uri != null &&
          uri.hasAuthority &&
          uri.host.isNotEmpty &&
          !uri.authority.contains('@') &&
          // Uri normalizes an empty user-info marker away; reject it in the
          // original authority too rather than silently accepting credentials.
          !RegExp(r'^[^:]+://[^/?#]*@').hasMatch(value) &&
          !uri.hasQuery &&
          !uri.hasFragment &&
          ['http', 'https'].contains(uri.scheme) &&
          (!uri.hasPort || (uri.port > 0 && uri.port <= 65535))) {
        return '${value.replaceFirst(RegExp(r'/+$'), '')}/';
      }
    } on FormatException {
      // Invalid ports/authorities must fail as configuration, without URL logs.
    }
    throw ArgumentError('$name must be an absolute HTTP(S) URL');
  }

  late final String apiBaseUrl;
  late final String discoveryBaseUrl;
}
