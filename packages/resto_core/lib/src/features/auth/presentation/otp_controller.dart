import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_error.dart';
import '../data/auth_repository.dart';
import '../domain/phone.dart';
import 'session_controller.dart';

class OtpChallenge {
  const OtpChallenge(this.phone, this.resendAt);
  final String phone;
  final DateTime resendAt;
  int remaining(DateTime now) =>
      ((resendAt.difference(now).inMilliseconds + 999) ~/ 1000).clamp(0, 60);
}

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
final otpProvider = NotifierProvider<OtpController, OtpChallenge?>(
  OtpController.new,
);

class OtpController extends Notifier<OtpChallenge?> {
  bool _busy = false;
  @override
  OtpChallenge? build() => null;

  Future<void> request(String phone) async {
    if (_busy) throw const AppError('busy');
    if (!RegExp(r'^\+994[1-9][0-9]{8}$').hasMatch(phone)) {
      throw const AppError('validation_failed', status: 422);
    }
    final now = ref.read(clockProvider)();
    if (state?.phone == phone && state!.remaining(now) > 0) {
      throw const AppError('cooldown', status: 429);
    }
    _busy = true;
    try {
      await ref.read(authRepositoryProvider).requestOtp(phone);
      if (ref.mounted) {
        state = OtpChallenge(
          phone,
          ref.read(clockProvider)().add(const Duration(seconds: 60)),
        );
      }
    } on AppError catch (error) {
      if (error.status == 429 && ref.mounted) {
        state = OtpChallenge(
          phone,
          ref.read(clockProvider)().add(const Duration(seconds: 60)),
        );
      }
      rethrow;
    } finally {
      _busy = false;
    }
  }

  Future<void> verify(String code, {bool Function()? isCurrent}) async {
    if (_busy) throw const AppError('busy');
    final challenge = state;
    if (challenge == null || !validOtp(code)) {
      throw const AppError('validation_failed', status: 422);
    }
    _busy = true;
    try {
      await ref
          .read(sessionProvider.notifier)
          .verifyLogin(
            challenge.phone,
            code,
            isCurrent: () =>
                ref.mounted &&
                identical(state, challenge) &&
                (isCurrent?.call() ?? true),
          );
      if (ref.mounted) state = null;
    } finally {
      _busy = false;
    }
  }
}
