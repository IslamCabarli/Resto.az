import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../menu/domain/cart.dart';
import '../../menu/presentation/cart_controller.dart';
import '../../menu/presentation/cart_widgets.dart';
import '../data/order_repository.dart';
import 'checkout_attempt.dart';
import 'order_widgets.dart';

final checkoutCouponsProvider = FutureProvider.autoDispose
    .family<List<Coupon>, int>((ref, userId) {
      final cancel = CancelToken();
      ref.onDispose(cancel.cancel);
      return ref.watch(orderRepositoryProvider).coupons(cancel);
    }, retry: (_, _) => null);

class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final revision = ref.watch(
      cartProvider.select((cart) => cart.checkoutRevision),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(l.checkout),
        leading: BackButton(
          onPressed: () async {
            final handled = await Navigator.of(context).maybePop();
            if (!handled && context.mounted) context.goNamed('cart');
          },
        ),
      ),
      body: SafeArea(
        child: SignedInOrder(
          checkout: true,
          builder: (id) => _CheckoutForm(id, key: ObjectKey(revision)),
        ),
      ),
    );
  }
}

class _CheckoutForm extends ConsumerStatefulWidget {
  const _CheckoutForm(this.userId, {super.key});
  final int userId;
  @override
  ConsumerState<_CheckoutForm> createState() => _CheckoutFormState();
}

class _CheckoutFormState extends ConsumerState<_CheckoutForm> {
  int? selectedId;
  bool busy = false;
  AppError? issue;

  // A QR link can replace the cart before this route has been disposed.
  bool isCurrent(CheckoutAttempt attempt) =>
      ref.read(sessionProvider).asData?.value?.id == widget.userId &&
      ref.read(checkoutAttemptProvider) == attempt;

  Future<void> submit(Cart cart, Coupon? selected) async {
    if (busy ||
        !identical(cart, ref.read(cartProvider)) ||
        ref.read(sessionProvider).asData?.value?.id != widget.userId) {
      return;
    }
    final previous = ref.read(checkoutAttemptProvider);
    if (previous == null &&
        selectedId != null &&
        (selected == null || !selected.available(DateTime.now()))) {
      setState(() {
        selectedId = null;
        issue = const AppError('coupon_expired', status: 422);
      });
      ref.invalidate(checkoutCouponsProvider(widget.userId));
      return;
    }
    final attempt = ref.read(checkoutAttemptProvider.notifier).begin(selected);
    setState(() {
      busy = true;
      issue = null;
    });
    try {
      final order = await ref
          .read(orderRepositoryProvider)
          .create(cart, attempt.coupon?.id, attemptKey: attempt.key);
      if (!mounted || !isCurrent(attempt)) return;
      ref.read(cartProvider.notifier).clear();
      if (ModalRoute.of(context)?.isCurrent != true) return;
      context.goNamed(
        'order',
        pathParameters: {'id': order.id.toString()},
        extra: (owner: widget.userId, order: order),
      );
    } catch (error) {
      if (!mounted || !isCurrent(attempt)) return;
      final failure = error is AppError ? error : const AppError('unexpected');
      // A retry may hit a rate limit even though the first call committed.
      if (failure.status == 422 ||
          (previous == null &&
              (const [401, 403, 429].contains(failure.status) ||
                  failure.code == 'storage'))) {
        ref.read(checkoutAttemptProvider.notifier).rejected(attempt);
      }
      setState(() {
        issue = failure;
        if (failure.status == 422) selectedId = null;
      });
      if (failure.status == 422) {
        ref.invalidate(checkoutCouponsProvider(widget.userId));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cart = ref.watch(cartProvider);
    if (cart.lines.isEmpty) return Center(child: Text(l.cartEmpty));
    if (cart.table == null) {
      return Center(
        child: FilledButton(
          onPressed: () => context.pushNamed('scan'),
          child: Text(l.scanTable),
        ),
      );
    }
    final provider = checkoutCouponsProvider(widget.userId);
    final available = ref.watch(provider);
    final now = DateTime.now();
    final coupons =
        available.asData?.value.where((c) => c.available(now)).toList() ??
        const <Coupon>[];
    final pending = ref.watch(checkoutAttemptProvider);
    final uncertain = pending != null;
    final selected = pending != null
        ? pending.coupon
        : coupons.where((c) => c.id == selectedId).firstOrNull;
    final reduction = (selected?.amountMinor ?? 0).clamp(0, cart.totalMinor);
    final failure = issue ?? available.error;
    final needsLogin = failure is AppError && failure.status == 401;
    return PopScope(
      canPop: !busy,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DiningContext(cart.restaurantId!, cart.table),
          const SizedBox(height: 16),
          for (final line in cart.lines.values)
            ReceiptLine(
              line.item.name,
              line.quantity,
              line.item.unitMinor,
              line.note,
            ),
          const Divider(height: 28),
          if (uncertain && selected != null)
            Text(l.couponNumber(selected.id))
          else if (available.isLoading)
            const LinearProgressIndicator()
          else if (available.hasError)
            TextButton(
              onPressed: () => ref.invalidate(provider),
              child: Text(l.retry),
            )
          else if (coupons.isEmpty || cart.totalMinor == 0)
            Text(l.couponEmpty)
          else
            DropdownButtonFormField<int>(
              key: ValueKey(selected?.id ?? 0),
              initialValue: selected?.id ?? 0,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.couponLabel),
              items: [
                DropdownMenuItem(value: 0, child: Text(l.couponNone)),
                for (final coupon in coupons)
                  DropdownMenuItem(
                    value: coupon.id,
                    child: Text(
                      '${l.couponNumber(coupon.id)} · ${previewMoney(context, coupon.amountMinor)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: busy || uncertain
                  ? null
                  : (id) => setState(() => selectedId = id == 0 ? null : id),
            ),
          const SizedBox(height: 22),
          PriceBreakdown(
            subtotal: cart.subtotalMinor,
            discount: cart.discountMinor,
            coupon: reduction,
            total: cart.totalMinor - reduction,
            estimate: true,
          ),
          const SizedBox(height: 16),
          if (uncertain && !busy) ...[
            Text(l.retryCheckoutHint),
            TextButton(
              onPressed: () => context.pushNamed('history'),
              child: Text(l.orderHistory),
            ),
            if (!needsLogin && !(failure is AppError && failure.status == 409))
              FilledButton(
                key: const ValueKey('retry-checkout'),
                onPressed: () => submit(cart, selected),
                child: Text(l.retryCheckout),
              ),
          ] else if (failure != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                failure is AppError && failure.status == 422
                    ? failure.fields.containsKey('items')
                          ? l.cartItemGone
                          : l.orderRejected
                    : errorMessage(l, failure),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (needsLogin)
            FilledButton(
              onPressed: () => context.pushNamed('phone', extra: 'checkout'),
              child: Text(l.signIn),
            )
          else if (!uncertain || busy)
            FilledButton(
              key: const ValueKey('place-order'),
              onPressed: busy || uncertain || available.asData == null
                  ? null
                  : () => submit(cart, selected),
              child: Text(busy ? l.pleaseWait : l.placeOrder),
            ),
        ],
      ),
    );
  }
}
