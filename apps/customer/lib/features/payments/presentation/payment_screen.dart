import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pay/pay.dart';

import '../../../core/api/app_error.dart';
import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/utils/money.dart';
import '../../orders/domain/order.dart';
import '../../orders/presentation/order_widgets.dart';
import '../data/payment_repository.dart';
import '../domain/payment_session.dart';

class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key, required this.initial});
  final Object? initial;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final seed = initial;
    return Scaffold(
      appBar: AppBar(title: Text(l.payment)),
      body: SafeArea(
        child: SignedInOrder(
          builder: (owner) {
            if (seed is! ({int owner, CustomerOrder order}) ||
                seed.owner != owner ||
                seed.order.status != OrderStatus.created) {
              return Center(
                child: TextButton(
                  onPressed: () => context.goNamed('history'),
                  child: Text(l.orderUnavailable),
                ),
              );
            }
            return _Payment(
              key: ValueKey(seed.order.id),
              owner: owner,
              order: seed.order,
            );
          },
        ),
      ),
    );
  }
}

class _Payment extends ConsumerStatefulWidget {
  const _Payment({super.key, required this.owner, required this.order});
  final int owner;
  final CustomerOrder order;
  @override
  ConsumerState<_Payment> createState() => _PaymentState();
}

class _PaymentState extends ConsumerState<_Payment> {
  CancelToken? pending;
  Object? failure;
  @override
  void dispose() {
    pending?.cancel();
    super.dispose();
  }

  Future<void> simulate() async {
    if (!kDebugMode || pending != null) return;
    final cancel = CancelToken();
    setState(() {
      pending = cancel;
      failure = null;
    });
    try {
      await ref
          .read(paymentRepositoryProvider)
          .simulate(
            widget.owner,
            widget.order,
            Platform.isIOS ? Wallet.apple : Wallet.google,
            cancel,
          );
      if (!mounted || cancel.isCancelled) return;
      // 202 is only an acknowledgement. The order tracker polls the server.
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.goNamed(
          'order',
          pathParameters: {'id': widget.order.id.toString()},
        );
      }
    } catch (error) {
      if (mounted && !cancel.isCancelled) {
        setState(() {
          pending = null;
          failure = error;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final order = widget.order;
    final error = failure;
    final blocked =
        error is AppError && const [401, 403, 404].contains(error.status);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (!blocked) ...[
          Text(
            l.orderNumber(order.id),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            formatMoney(order.totalMinor, locale: l.localeName),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 24),
          const _WalletPreview(),
          const SizedBox(height: 12),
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
              onPressed: pending == null ? simulate : null,
              child: Text(
                pending != null
                    ? l.paymentSending
                    : error != null
                    ? l.retry
                    : l.simulatePayment,
              ),
            ),
        ],
        TextButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.goNamed('history'),
          child: Text(l.orderStatus),
        ),
      ],
    );
  }
}

// Native button artwork only. No merchant, gateway, wallet sheet or live callback.
class _WalletPreview extends StatelessWidget {
  const _WalletPreview();
  static final _testConfig = PaymentConfiguration.fromJsonString('''{
    "provider":"google_pay","data":{"environment":"TEST","apiVersion":2,"apiVersionMinor":0,
    "allowedPaymentMethods":[{"type":"CARD","parameters":{"allowedAuthMethods":["PAN_ONLY","CRYPTOGRAM_3DS"],"allowedCardNetworks":["MASTERCARD","VISA"]}}]}}
  ''');
  @override
  Widget build(BuildContext context) {
    if (!Platform.isIOS && !Platform.isAndroid) return const SizedBox.shrink();
    return Semantics(
      button: true,
      enabled: false,
      label: Platform.isIOS ? 'Apple Pay' : 'Google Pay',
      excludeSemantics: true,
      child: IgnorePointer(
        child: Opacity(
          opacity: 0.55,
          child: SizedBox(
            height: 52,
            child: Platform.isIOS
                ? RawApplePayButton()
                : RawGooglePayButton(paymentConfiguration: _testConfig),
          ),
        ),
      ),
    );
  }
}
