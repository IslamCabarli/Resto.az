import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../auth/presentation/session_controller.dart';
import '../../menu/presentation/cart_widgets.dart';

class SignedInOrder extends ConsumerWidget {
  const SignedInOrder({
    super.key,
    required this.builder,
    this.checkout = false,
  });
  final Widget Function(int userId) builder;
  final bool checkout;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final auth = ref.watch(sessionProvider);
    final user = auth.asData?.value;
    if (user != null) {
      return KeyedSubtree(key: ValueKey(user.id), child: builder(user.id));
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            if (auth.isLoading)
              const CircularProgressIndicator()
            else if (auth.hasError) ...[
              Text(errorMessage(l, auth.error!)),
              TextButton(
                onPressed: () => ref.read(sessionProvider.notifier).retry(),
                child: Text(l.retry),
              ),
            ] else ...[
              if (checkout) Text(l.checkoutSignIn),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.pushNamed(
                  'phone',
                  extra: checkout ? 'checkout' : null,
                ),
                child: Text(l.signIn),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PriceBreakdown extends StatelessWidget {
  const PriceBreakdown({
    super.key,
    required this.subtotal,
    required this.discount,
    required this.coupon,
    required this.total,
    this.estimate = false,
  });
  final int subtotal, discount, coupon, total;
  final bool estimate;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget amount(String label, int value, {bool strong = false}) {
      final style = strong
          ? Theme.of(context).textTheme.titleLarge
          : Theme.of(context).textTheme.bodyLarge;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 10,
          children: [
            Text(label, style: style),
            Text(previewMoney(context, value), style: style),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        amount(l.cartSubtotal, subtotal),
        amount(l.cartDiscount, -discount),
        amount(l.couponLabel, -coupon),
        const Divider(),
        amount(estimate ? l.cartEstimate : l.orderTotal, total, strong: true),
        if (estimate) Text(l.previewNotice),
      ],
    );
  }
}

class ReceiptLine extends StatelessWidget {
  const ReceiptLine(
    this.name,
    this.quantity,
    this.unitMinor,
    this.note, {
    super.key,
  });
  final String name;
  final int quantity, unitMinor;
  final String? note;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(name, style: Theme.of(context).textTheme.titleMedium),
            Text('$quantity × ${previewMoney(context, unitMinor)}'),
          ],
        ),
        if (note != null && note!.trim().isNotEmpty) Text(note!),
      ],
    ),
  );
}
