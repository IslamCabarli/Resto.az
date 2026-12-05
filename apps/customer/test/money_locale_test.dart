import 'package:customer/core/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Money keeps integer qepik and localizes display without changing invariant output', () {
    expect(formatMoney(3500), '35.00 ₼');
    expect(formatMoney(3501, locale: 'az'), '35,01 ₼');
    expect(formatMoney(3501, locale: 'ru'), '35,01 ₼');
    expect(formatMoney(3501, locale: 'en'), '35.01 ₼');
    expect(formatMoney(-1, locale: 'az'), '-0,01 ₼');
    expect(formatMoney(0, locale: 'ru'), '0,00 ₼');
  });
}
