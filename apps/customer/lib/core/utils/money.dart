/// Format qepik using integer arithmetic only. Does not calculate order totals.
String formatMoney(int minor) {
  final absolute = minor.abs();
  final sign = minor < 0 ? '-' : '';
  final whole = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  return '$sign$whole.$fraction ₼';
}
