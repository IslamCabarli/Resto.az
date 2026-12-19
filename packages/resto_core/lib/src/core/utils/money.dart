import 'package:intl/intl.dart';

/// Format qepik using integer arithmetic only. Does not calculate order totals.
/// Omit locale for the invariant API/debug format (3500 -> 35.00 ₼).
String formatMoney(int minor, {String? locale}) {
  final absolute = minor.abs();
  final sign = minor < 0 ? '-' : '';
  final whole = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  final formatter = locale == null ? null : NumberFormat.decimalPattern(locale);
  final major = formatter?.format(whole) ?? whole.toString();
  final separator = formatter?.symbols.DECIMAL_SEP ?? '.';
  return '$sign$major$separator$fraction ₼';
}
