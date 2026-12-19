import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/app_error.dart';
import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../menu/presentation/cart_widgets.dart';
import '../../payments/data/payment_repository.dart';
import '../../reviews/presentation/review_action.dart';
import '../data/order_repository.dart';
import '../domain/order.dart';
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

class _OrderTrackerState extends ConsumerState<_OrderTracker>
    with WidgetsBindingObserver {
  CustomerOrder? order;
  Object? issue;
  Timer? timer;
  CancelToken? pending;
  bool foreground = true;
  bool paying = false;
  int confirmationsLeft = 0;

  Future<void> pay(CustomerOrder current) async {
    if (paying || current.status != OrderStatus.created) return;
    paying = true;
    cancel();
    final accepted = await context.pushNamed<bool>(
      'payment',
      extra: (owner: widget.owner, order: current),
    );
    if (!mounted) return;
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
    order = widget.initial;
    schedule();
    if (order == null) fetch();
  }

  void schedule() {
    if (!foreground || paying || stopped) {
      timer?.cancel();
      timer = null;
    } else {
      // Keep the five-second cadence; skip ticks during slow requests.
      timer ??= Timer.periodic(const Duration(seconds: 5), (_) => fetch());
    }
  }

  void cancel() {
    timer?.cancel();
    timer = null;
    pending?.cancel();
    pending = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (!foreground) {
      cancel();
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

  Future<void> fetch() async {
    if (pending != null || !foreground || paying) return;
    final request = CancelToken();
    pending = request;
    try {
      final latest = await ref
          .read(orderRepositoryProvider)
          .detail(widget.id, request);
      if (!mounted || request.isCancelled) return;
      if (latest.status != OrderStatus.created &&
          (order == null || order!.status == OrderStatus.created)) {
        unawaited(
          ref.read(paymentRepositoryProvider).forget(widget.owner, latest.id),
        );
      }
      setState(() {
        if (confirmationsLeft > 0) confirmationsLeft--;
        order = latest;
        issue = null;
      });
    } catch (error) {
      if (!mounted || request.isCancelled) return;
      setState(() {
        issue = error;
        if (stopped) order = null;
      });
    } finally {
      if (mounted && identical(request, pending)) {
        pending = null;
        schedule();
      }
    }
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
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (current.status == OrderStatus.created && error == null)
            if (confirmationsLeft > 0)
              Text(l.paymentPending, key: const ValueKey('payment-pending'))
            else
              FilledButton(
                key: const ValueKey('pay-order'),
                onPressed: () => pay(current),
                child: Text(l.payment),
              ),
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
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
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
