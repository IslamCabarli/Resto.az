import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';

// Presentation only: no provider, transport, credential or payment state mutation.
class PaymentMethodSheet extends StatelessWidget {
  const PaymentMethodSheet({
    super.key,
    required this.order,
    required this.sending,
    required this.error,
    required this.onSimulate,
    required this.onStatus,
    this.walletPreview,
  });

  final CustomerOrder order;
  final bool sending;
  final Object? error;
  final VoidCallback onSimulate;
  final VoidCallback onStatus;
  final Widget? walletPreview;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final error = this.error;
    final blocked =
        error is AppError && const [401, 403, 404].contains(error.status);
    return ListView(
      padding: const EdgeInsets.all(AppTheme.margin),
      children: [
        if (!blocked) ...[
          Text(
            l.orderNumber(order.id),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            formatMoney(order.totalMinor, locale: l.localeName),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          if (walletPreview case final preview?) ...[
            preview,
            const SizedBox(height: 12),
          ],
          Text(l.walletUnavailable),
        ],
        if (kDebugMode) ...[
          const Divider(height: 40),
          Text(l.simulationInfo),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                blocked ? l.orderUnavailable : errorMessage(l, error),
                key: const ValueKey('payment-error'),
              ),
            ),
          if (!blocked)
            FilledButton(
              key: const ValueKey('simulate'),
              onPressed: sending ? null : onSimulate,
              child: Text(
                sending
                    ? l.paymentSending
                    : error != null
                    ? l.retry
                    : l.simulatePayment,
              ),
            ),
        ],
        TextButton(
          onPressed: sending ? null : onStatus,
          child: Text(l.orderStatus),
        ),
      ],
    );
  }
}
