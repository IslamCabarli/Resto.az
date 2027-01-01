import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resto_core/resto_core.dart';
import 'package:uuid/uuid.dart';

import '../../menu/presentation/cart_controller.dart';

// A checkout lives as long as its in-memory cart and owner, not the route.
// Never persist cart contents or order notes. Edits are a new intent.
typedef CheckoutAttempt = ({String key, Coupon? coupon});
final checkoutAttemptProvider =
    NotifierProvider<AttemptController, CheckoutAttempt?>(
      AttemptController.new,
    );

class AttemptController extends Notifier<CheckoutAttempt?> {
  @override
  CheckoutAttempt? build() {
    ref.watch(sessionProvider.select((s) => s.asData?.value?.id));
    ref.watch(cartProvider.select((cart) => cart.checkoutRevision));
    return null;
  }

  CheckoutAttempt begin(Coupon? coupon) {
    final pending = state;
    if (pending != null) return pending;
    final attempt = (key: const Uuid().v4(), coupon: coupon);
    state = attempt;
    return attempt;
  }

  void rejected(CheckoutAttempt attempt) {
    if (state == attempt) state = null;
  }
}
