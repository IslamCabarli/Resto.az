import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../menu/presentation/cart_widgets.dart';
import '../../payments/data/payment_repository.dart';
import '../../reviews/presentation/review_action.dart';
import '../data/order_repository.dart';
import 'order_widgets.dart';

String orderStatusLabel(AppLocalizations l, OrderStatus status) =>
    switch (status) {
      OrderStatus.created => l.orderCreated,
      OrderStatus.paid => l.orderPaid,
      OrderStatus.accepted => l.orderAccepted,
      OrderStatus.preparing => l.orderPreparing,
      OrderStatus.ready => l.orderReady,
      OrderStatus.served => l.orderServed,
      OrderStatus.cancelled => l.orderCancelled,
      OrderStatus.refunded => l.orderRefunded,
    };

class OrderScreen extends StatelessWidget {
  const OrderScreen({super.key, required this.id, this.initial});
  final int id;
  final Object? initial;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.orderStatus),
        actions: [
          IconButton(
            tooltip: l.backHome,
            onPressed: () => context.goNamed('restaurants'),
            icon: const Icon(Icons.home_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: SignedInOrder(
          builder: (owner) {
            final seed = initial;
            final order =
                seed is ({int owner, CustomerOrder order}) &&
                    seed.owner == owner &&
                    seed.order.id == id
                ? seed.order
                : null;
            return _OrderTracker(
              key: ValueKey(id),
              id: id,
              owner: owner,
              initial: order,
            );
          },
        ),
      ),
    );
  }
}

class _OrderTracker extends ConsumerStatefulWidget {
  const _OrderTracker({
    super.key,
    required this.id,
    required this.owner,
    this.initial,
  });
  final int owner;
  final int id;
  final CustomerOrder? initial;
  @override
  ConsumerState<_OrderTracker> createState() => _OrderTrackerState();
}

enum _Cancellation { idle, confirming, sending, blocked, unknown }

// Only an ordinary timer tick may accept a choice while reading. Resume,
// payment reconciliation, cancellation and retries remain blocking.
enum _ReadMode { blocking, background, waitingForPaymentSheet }

class _OrderTrackerState extends ConsumerState<_OrderTracker>
    with WidgetsBindingObserver {
  CustomerOrder? order;
  Object? issue;
  Timer? timer;
  CancelToken? pending;
  bool foreground = true;
  bool paying = false;
  _ReadMode readMode = _ReadMode.blocking;
  int confirmationsLeft = 0;
  _Cancellation cancellation = _Cancellation.idle;

  bool get ownsOrder =>
      mounted && ref.read(sessionProvider).asData?.value?.id == widget.owner;

  bool get canAct =>
      foreground &&
      !paying &&
      pending == null &&
      confirmationsLeft == 0 &&
      issue == null &&
      order?.status == OrderStatus.created;

  bool get canChoose =>
      cancellation != _Cancellation.confirming &&
      (canAct || readMode == _ReadMode.background);

  void beginCancellation() {
    if (!ownsOrder || !canChoose || cancellation == _Cancellation.blocked) {
      return;
    }
    setState(() => cancellation = _Cancellation.confirming);
  }

  Future<void> pay(CustomerOrder displayed) async {
    final current = order;
    if (!ownsOrder ||
        !canChoose ||
        current == null ||
        current.id != displayed.id ||
        current.createdAt != displayed.createdAt ||
        current.totalMinor != displayed.totalMinor ||
        current.table != displayed.table) {
      return;
    }
    if (readMode == _ReadMode.background) {
      setState(() => readMode = _ReadMode.waitingForPaymentSheet);
      return;
    }
    setState(() => paying = true);
    cancel();
    final accepted = await context.pushNamed<bool>(
      'payment',
      extra: (owner: widget.owner, order: current),
    );
    if (!ownsOrder) return;
    setState(() {
      paying = false;
      confirmationsLeft = accepted == true ? 6 : 0;
    });
    schedule();
    await fetch();
  }

  bool get stopped =>
      order?.status.terminal == true ||
      (issue is AppError &&
          const [401, 403, 404].contains((issue as AppError).status));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    order = widget.initial;
    schedule();
    if (order == null) fetch();
  }

  void schedule() {
    if (!foreground ||
        paying ||
        cancellation == _Cancellation.sending ||
        stopped) {
      timer?.cancel();
      timer = null;
    } else {
      // Keep the five-second cadence; skip ticks during slow requests.
      timer ??= Timer.periodic(
        const Duration(seconds: 5),
        (_) => _request(periodic: true),
      );
    }
  }

  void cancel() {
    timer?.cancel();
    timer = null;
    pending?.cancel();
    pending = null;
    readMode = _ReadMode.blocking;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (!foreground) {
      cancel();
      setState(() {
        // A cancelled transport cannot tell us whether the server committed.
        if (cancellation == _Cancellation.sending) {
          cancellation = _Cancellation.unknown;
        } else if (cancellation == _Cancellation.confirming) {
          cancellation = _Cancellation.idle;
        }
      });
    } else if (!stopped) {
      schedule();
      fetch();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cancel();
    super.dispose();
  }

  Future<void> fetch() => _request();

  bool _active(CancelToken request) =>
      ownsOrder &&
      foreground &&
      identical(request, pending) &&
      !request.isCancelled;

  Future<void> _request({
    bool submitCancel = false,
    bool periodic = false,
  }) async {
    if (!ownsOrder || pending != null || !foreground || paying) return;
    if (submitCancel && (!canAct || cancellation != _Cancellation.confirming)) {
      return;
    }
    final request = CancelToken();
    CustomerOrder? paymentChoice;
    setState(() {
      if (periodic && canAct && cancellation == _Cancellation.idle) {
        readMode = _ReadMode.background;
      }
      pending = request;
      if (submitCancel) cancellation = _Cancellation.sending;
    });
    if (submitCancel) schedule();
    var reconcile = false;
    try {
      final repository = ref.read(orderRepositoryProvider);
      final latest = submitCancel
          ? await repository.cancelUnpaid(widget.id, request)
          : await repository.detail(widget.id, request);
      if (!_active(request)) return;
      if (submitCancel &&
          (latest.id != widget.id || latest.status != OrderStatus.cancelled)) {
        throw const AppError('invalid_response');
      }
      if (latest.status != OrderStatus.created &&
          (order == null || order!.status == OrderStatus.created)) {
        unawaited(
          ref.read(paymentRepositoryProvider).forget(widget.owner, latest.id),
        );
      }
      // Remember only the displayed receipt, never a financial operation.
      // After the read, pay() rechecks ownership, status, table and amount.
      if (readMode == _ReadMode.waitingForPaymentSheet) {
        paymentChoice = order;
      }
      setState(() {
        if (confirmationsLeft > 0) confirmationsLeft--;
        order = latest;
        issue = null;
        if (latest.status != OrderStatus.created &&
            !(latest.status == OrderStatus.paid &&
                cancellation == _Cancellation.blocked)) {
          cancellation = _Cancellation.idle;
        }
      });
    } catch (error) {
      if (!_active(request)) return;
      setState(() {
        issue = error;
        if (stopped) {
          order = null;
          cancellation = _Cancellation.idle;
        } else if (submitCancel) {
          cancellation = error is AppError && error.status == 409
              ? _Cancellation.blocked
              : _Cancellation.unknown;
          issue = null;
          reconcile = true;
        } else if (cancellation == _Cancellation.confirming) {
          cancellation = _Cancellation.idle;
        }
      });
    } finally {
      if (_active(request)) {
        pending = null;
        readMode = _ReadMode.blocking;
        schedule();
      }
    }
    if (paymentChoice != null &&
        mounted &&
        ModalRoute.of(context)?.isCurrent == true) {
      await pay(paymentChoice);
    }
    // Never replay a POST. Only a fresh detail response can unlock actions.
    if (reconcile) await fetch();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final current = order;
    final error = issue;
    if (current == null && error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null) ...[
              Text(
                current != null
                    ? l.orderRefreshError
                    : error is AppError && error.status == 404
                    ? l.orderUnavailable
                    : errorMessage(l, error),
              ),
              if (error is AppError && error.status == 401)
                TextButton(
                  onPressed: () => context.pushNamed('phone'),
                  child: Text(l.signIn),
                )
              else
                TextButton(onPressed: fetch, child: Text(l.retry)),
            ],
            if (current != null) ...[
              Text(
                l.orderNumber(current.id),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              DiningContext(current.table.restaurantId, current.table),
              const SizedBox(height: 12),
              Text(
                orderStatusLabel(l, current.status),
                key: const ValueKey('current-status'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: current.status == OrderStatus.cancelled
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).colorScheme.primary,
                ),
              ),
              if (current.status == OrderStatus.cancelled)
                Text(l.cancelNotRefund),
              if (cancellation == _Cancellation.blocked)
                Text(l.cancelOrderBlocked),
              if (cancellation == _Cancellation.unknown)
                Text(l.cancelOrderUnknown),
              if (current.status == OrderStatus.created &&
                  error == null &&
                  !paying)
                if (confirmationsLeft > 0)
                  Text(l.paymentPending, key: const ValueKey('payment-pending'))
                else if (readMode == _ReadMode.waitingForPaymentSheet)
                  const LinearProgressIndicator(
                    key: ValueKey('waiting-for-order'),
                  )
                else if (cancellation == _Cancellation.sending)
                  const LinearProgressIndicator()
                else if (cancellation == _Cancellation.confirming) ...[
                  Text(l.cancelOrderConfirm),
                  FilledButton(
                    key: const ValueKey('confirm-cancel'),
                    onPressed: canAct
                        ? () => _request(submitCancel: true)
                        : null,
                    child: Text(l.cancelOrder),
                  ),
                  TextButton(
                    onPressed: () {
                      if (cancellation == _Cancellation.confirming) {
                        setState(() => cancellation = _Cancellation.idle);
                      }
                    },
                    child: Text(l.keepOrder),
                  ),
                ] else ...[
                  FilledButton(
                    key: const ValueKey('pay-order'),
                    onPressed: canChoose ? () => pay(current) : null,
                    child: Text(l.payment),
                  ),
                  if (cancellation != _Cancellation.blocked)
                    TextButton(
                      key: const ValueKey('cancel-order'),
                      onPressed: canChoose ? beginCancellation : null,
                      child: Text(l.cancelOrder),
                    ),
                ],
            ],
          ],
        ),
        if (current != null) ...[
          if (current.status == OrderStatus.served) ReviewAction(current),
          if (current.status != OrderStatus.cancelled &&
              current.status != OrderStatus.refunded)
            for (final stage in OrderStatus.values.takeWhile(
              (s) => s != OrderStatus.cancelled,
            ))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      stage.index <= current.status.index
                          ? AppTheme.doneIcon
                          : AppTheme.waitingIcon,
                      color: stage.index <= current.status.index
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(orderStatusLabel(l, stage))),
                  ],
                ),
              ),
          const Divider(height: 24),
          for (final line in current.items)
            ReceiptLine(line.name, line.quantity, line.unitMinor, line.note),
          const Divider(height: 24),
          PriceBreakdown(
            key: const ValueKey('order-summary'),
            subtotal: current.subtotalMinor,
            discount: current.discountMinor,
            coupon: current.couponMinor,
            total: current.totalMinor,
          ),
        ],
      ],
    );
  }
}
