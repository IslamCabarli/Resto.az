import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_error.dart';
import '../../../core/storage/app_storage.dart';
import '../../profile/data/profile_repository.dart';
import '../data/auth_repository.dart';
import '../domain/auth_user.dart';

final sessionProvider = AsyncNotifierProvider<SessionController, AuthUser?>(
  SessionController.new,
  retry: (_, _) => null,
);

class SessionController extends AsyncNotifier<AuthUser?> {
  Future<void> _tail = Future<void>.value();
  Future<void>? _logoutFuture;
  int _sessionEpoch = 0;

  @override
  Future<AuthUser?> build() => _restore();

  Future<AuthUser?> _restore() async {
    final storage = ref.read(storageProvider);
    String? token;
    try {
      token = await storage.read(StorageKeys.token);
    } catch (_) {
      throw const AppError('storage');
    }
    if (!ref.mounted) throw const AppError('cancelled');
    if (token == null || token.isEmpty) return null;
    try {
      return await ref.read(authRepositoryProvider).me();
    } on AppError catch (error) {
      if (error.status == 401) {
        try {
          await storage.delete(StorageKeys.token);
        } catch (_) {
          throw const AppError('storage');
        }
        return null;
      }
      // A network/server failure must not erase the saved session.
      rethrow;
    }
  }

  // Serialize restoration, acceptance and the ENTIRE revoke/delete operation.
  // In particular, the auth interceptor must read the token while later logins
  // are still queued, and delayed revocation must not delete a newer token.
  Future<void> _serialize(Future<void> Function() action) {
    final next = _tail.then((_) async {
      try {
        await future; // Let initial /me restoration settle first.
      } catch (_) {
        // Login/logout/retry must remain possible after restoration failure.
      }
      if (!ref.mounted) throw const AppError('cancelled');
      await action();
    });
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  // Verification can outlive the OTP route or a completely different login.
  // Keep the network outside the queue so logout never waits for verification;
  // check again INSIDE it, immediately before committing the credential.
  Future<void> verifyLogin(
    String phone,
    String code, {
    required bool Function() isCurrent,
  }) async {
    final epoch = _sessionEpoch;
    final result = await ref
        .read(authRepositoryProvider)
        .verifyOtp(phone, code);
    if (!ref.mounted) throw const AppError('cancelled');
    await accept(
      result,
      isCurrent: () =>
          epoch == _sessionEpoch && state.asData?.value == null && isCurrent(),
    );
  }

  Future<void> accept(
    ({String token, AuthUser user}) result, {
    bool Function()? isCurrent,
  }) => _serialize(() async {
    if (isCurrent != null && !isCurrent()) throw const AppError('cancelled');
    try {
      await ref.read(storageProvider).write(StorageKeys.token, result.token);
    } catch (_) {
      throw const AppError('storage');
    }
    _sessionEpoch++;
    if (ref.mounted) state = AsyncData(result.user);
  });

  Future<void> updateProfile(int owner, {String? name, String? locale}) =>
      _serialize(() async {
        if (state.asData?.value?.id != owner) throw const AppError('cancelled');
        final user = await ref
            .read(profileRepositoryProvider)
            .update(owner, name: name, locale: locale);
        if (ref.mounted && state.asData?.value?.id == owner) {
          state = AsyncData(user);
        }
      });

  Future<void> retry() => _serialize(() async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(_restore);
    if (ref.mounted) state = result;
  });

  Future<void> deleteAccount(int owner) => _serialize(() async {
    final user = state.asData?.value;
    if (user == null ||
        user.id != owner ||
        user.role != 'guest' ||
        user.restaurantId != null) {
      throw const AppError('cancelled');
    }
    final storage = ref.read(storageProvider);
    AppError? expired;
    try {
      await ref.read(profileRepositoryProvider).deleteAccount();
    } on AppError catch (error) {
      // An expired token is not confirmation of erasure. Never auto-retry.
      if (error.status != 401) rethrow;
      expired = error;
    }
    try {
      await storage.delete(StorageKeys.token);
    } catch (_) {
      throw const AppError('storage');
    } finally {
      // Even if secure storage fails, never leave a revoked profile on screen.
      _sessionEpoch++;
      if (ref.mounted) state = const AsyncData(null);
    }
    if (expired != null) throw expired;
  });

  Future<void> logout() {
    final pending = _logoutFuture;
    if (pending != null) return pending;
    return _logoutFuture = _serialize(() async {
      final storage = ref.read(storageProvider);
      String? token;
      try {
        token = await storage.read(StorageKeys.token);
      } catch (_) {
        throw const AppError('storage');
      }
      if (token != null && token.isNotEmpty) {
        try {
          // No body. Revoke on the server BEFORE deleting the local credential.
          await ref.read(authRepositoryProvider).logout();
        } on AppError catch (error) {
          // Already-invalid credentials can be removed safely. Network/5xx (or
          // any other failure) must leave both token and current state intact.
          if (error.status != 401) rethrow;
        }
        try {
          await storage.delete(StorageKeys.token);
        } catch (_) {
          // Retain the session presentation and allow retry: the next revoke
          // may return 401, after which secure deletion is attempted again.
          throw const AppError('storage');
        }
      }
      _sessionEpoch++;
      if (ref.mounted) state = const AsyncData(null);
    }).whenComplete(() => _logoutFuture = null);
  }
}
