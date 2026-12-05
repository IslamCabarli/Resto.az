import 'package:customer/features/auth/presentation/az_phone_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const formatter = AzPhoneFormatter();
  test(
    'Pasted E164 and formatted national numbers retain the correct recipient',
    () {
      for (final input in [
        '+994501234567',
        '+994 (50) 123-45-67',
        '994501234567',
        '50 123 45 67',
      ]) {
        final result = formatter.formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(text: input),
        );
        expect(result.text, '501234567');
        expect(result.selection.baseOffset, 9);
      }
    },
  );
  test('Foreign, overlong and alphabetic input are not silently truncated', () {
    const old = TextEditingValue(text: '50');
    for (final input in ['+90501234567', '5012345678', 'wrong123456789']) {
      expect(
        formatter.formatEditUpdate(old, TextEditingValue(text: input)),
        old,
      );
    }
  });
  test('Normal typing and deletion work', () {
    expect(
      formatter
          .formatEditUpdate(
            TextEditingValue.empty,
            const TextEditingValue(text: '5'),
          )
          .text,
      '5',
    );
    expect(
      formatter
          .formatEditUpdate(
            const TextEditingValue(text: '5'),
            TextEditingValue.empty,
          )
          .text,
      '',
    );
  });
}
