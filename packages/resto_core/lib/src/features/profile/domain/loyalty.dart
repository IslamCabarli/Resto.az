import '../../restaurants/domain/restaurant.dart';
import '../../../core/api/app_error.dart';

class Loyalty {
  const Loyalty._(
    this.count,
    this.requiredCount,
    this.minimumMinor,
    this.rewardMinor,
  );
  final int count, requiredCount, minimumMinor, rewardMinor;
  factory Loyalty.fromJson(Object? value) {
    final j = jsonObject(value);
    final count = jsonInt(j['qualifying_payments_count']);
    final requiredCount = jsonInt(j['required_payments'], minimum: 1);
    if (count >= requiredCount) throw const AppError('invalid_response');
    return Loyalty._(
      count,
      requiredCount,
      jsonInt(j['min_payment_minor'], minimum: 1),
      jsonInt(j['coupon_amount_minor'], minimum: 1),
    );
  }
}
