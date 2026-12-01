import 'package:flutter/services.dart';

/// Accept a national number or a pasted full +994 number without silently
/// truncating a foreign/too-long number into a different recipient.
class AzPhoneFormatter extends TextInputFormatter {
  const AzPhoneFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.trim();
    if (raw.startsWith('+') && !raw.startsWith('+994')) return oldValue;
    var digits = raw.replaceAll(RegExp(r'[\s()+-]'), '');
    if (!RegExp(r'^[0-9]*$').hasMatch(digits)) return oldValue;
    if (digits.length == 12 && digits.startsWith('994')) {
      digits = digits.substring(3);
    }
    if (digits.length > 9) return oldValue;
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
