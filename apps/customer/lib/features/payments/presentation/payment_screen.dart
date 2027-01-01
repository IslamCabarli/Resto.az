import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pay/pay.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../orders/presentation/order_widgets.dart';
import '../data/payment_repository.dart';
import '../domain/payment_session.dart';
import '../domain/wallet_config.dart';
import 'payment_method_sheet.dart';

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
  Timer? deadline;
  Object? failure;
  bool? statusResult;

  @override
  void dispose() {
    deadline?.cancel();
    pending?.cancel();
    super.dispose();
  }

  void showStatus({bool accepted = false}) {
    // Never pop an unrelated route. A temporary overlay may have opened
    // during the request; keep a status-only exit when it is dismissed.
    if (ModalRoute.of(context)?.isCurrent != true) {
      setState(() {
        pending = null;
        statusResult = accepted;
      });
      return;
    }
    if (context.canPop()) {
      context.pop(accepted);
    } else {
      context.goNamed(
        'order',
        pathParameters: {'id': widget.order.id.toString()},
      );
    }
  }

  Future<void> simulate() async {
    if (!kDebugMode ||
        pending != null ||
        statusResult != null ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final cancel = CancelToken();
    setState(() {
      pending = cancel;
      failure = null;
    });
    // Also bound storage waits and the combined two-request chain. Stopping
    // our wait cannot undo a request the server has already accepted.
    deadline = Timer(const Duration(seconds: 30), () {
      cancel.cancel();
      if (mounted) showStatus();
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
      showStatus(accepted: true);
    } catch (error) {
      if (mounted && !cancel.isCancelled) {
        // A conflict is not a payment result. Re-read the order rather than
        // offering another POST against a possibly stale receipt.
        if (error is AppError && error.status == 409) {
          showStatus();
          return;
        }
        setState(() {
          pending = null;
          failure = error;
        });
      }
    } finally {
      deadline?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    const settings = WalletConfig.fromEnvironment();
    final wallet = Platform.isIOS ? Wallet.apple : Wallet.google;
    return PopScope<bool>(
      canPop: pending == null,
      child: statusResult != null
          ? Center(
              child: TextButton(
                onPressed: () => showStatus(accepted: statusResult!),
                child: Text(AppLocalizations.of(context).orderStatus),
              ),
            )
          : PaymentMethodSheet(
              order: widget.order,
              sending: pending != null,
              error: failure,
              onSimulate: simulate,
              onStatus: () {
                if (pending == null) showStatus();
              },
              walletPreview: settings.canPreview(wallet)
                  ? const _WalletPreview()
                  : null,
            ),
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
