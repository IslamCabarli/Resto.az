/// Only the configured host and one canonical, URL-safe token segment.
/// Match the original text before URI normalization (no escapes or dot paths).
abstract final class TableQr {
  static const host = String.fromEnvironment(
    'QR_HOST',
    defaultValue: 'resto.az',
  );
  static final _label = RegExp(
    r'^[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$',
  );
  static final _token = RegExp(r'^[a-zA-Z0-9._~-]{8,255}$');

  static bool validToken(String value) => _token.hasMatch(value);

  static String? parse(String? value, {String expectedHost = host}) {
    if (value == null ||
        value.length > 520 ||
        expectedHost.length > 253 ||
        !expectedHost.split('.').every(_label.hasMatch)) {
      return null;
    }
    final prefix = 'https://$expectedHost';
    if (value.length <= prefix.length ||
        value.substring(0, prefix.length).toLowerCase() !=
            prefix.toLowerCase() ||
        !value.startsWith('/t/', prefix.length)) {
      return null;
    }
    final token = value.substring(prefix.length + 3);
    return validToken(token) ? token : null;
  }
}
