import '../../../core/api/app_error.dart';
import '../../restaurants/domain/restaurant.dart';

// Only canonical UUIDs can ever become a segment in the authenticated URL.
bool isPaymentUuid(String value) =>
    value.length == 36 &&
    RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
      caseSensitive: false,
    ).hasMatch(value);

enum Wallet {
  google('google_pay'),
  apple('apple_pay');

  const Wallet(this.code);
  final String code;
}

class SandboxSession {
  const SandboxSession._(this.id);
  final String id;

  factory SandboxSession.parse(Object? response, Wallet wallet, int total) {
    final data = jsonObject(jsonObject(response)['data']);
    final payload = jsonObject(data['client_payload']);
    final id = payload['session_id'];
    jsonInt(data['payment_id'], minimum: 1);
    if (data['method'] != wallet.code ||
        jsonInt(data['amount_minor']) != total ||
        payload['provider'] != 'fake' ||
        id is! String ||
        !isPaymentUuid(id)) {
      throw const AppError('invalid_response');
    }
    return SandboxSession._(id);
  }
}
