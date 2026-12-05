String? normalizeAzPhone(String national) {
  final digits = national.replaceAll(RegExp(r'[\s()-]'), '');
  if (!RegExp(r'^[1-9][0-9]{8}$').hasMatch(digits)) return null;
  return '+994$digits';
}

bool validOtp(String code) => RegExp(r'^[0-9]{6}$').hasMatch(code);
