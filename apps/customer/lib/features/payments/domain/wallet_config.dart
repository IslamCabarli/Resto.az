import 'payment_session.dart';

/// Public identifiers only. This controls artwork, never payment authorization.
final class WalletConfig {
  const WalletConfig({
    this.enabled = false,
    this.appleId = '',
    this.googleId = '',
  });

  const WalletConfig.fromEnvironment()
    : enabled = const bool.fromEnvironment('WALLET_PAY_ENABLED'),
      appleId = const String.fromEnvironment('APPLE_PAY_MERCHANT_ID'),
      googleId = const String.fromEnvironment('GOOGLE_PAY_MERCHANT_ID');

  final bool enabled;
  final String appleId;
  final String googleId;

  bool canPreview(Wallet method) {
    if (!enabled) return false;
    final id = method == Wallet.apple ? appleId : googleId;
    return RegExp(r'^[a-zA-Z0-9_.-]+$').hasMatch(id) &&
        (method != Wallet.apple ||
            (id.startsWith('merchant.') && id.length > 9));
  }
}
