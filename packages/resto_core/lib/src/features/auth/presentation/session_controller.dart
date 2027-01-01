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

// Distinguish a revoked token from a storage read failure: retry must
// finish local cleanup, not attempt to restore the rejected credential.
class _CleanupPending extends AppError {
  const _CleanupPending() : super('storage');
}

class SessionController extends AsyncNotifier<AuthUser?> {
  Future<void> _tail = Future<void>.value();
  Future<void>? _logoutFuture;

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
      if (error.status == 401) return _removeRevokedToken(storage);
      // A network/server failure must not erase the saved session.
      rethrow;
    }
  }

  Future<AuthUser?> _removeRevokedToken(AppStorage storage) async {
    try {
      await storage.delete(StorageKeys.token);
    } catch (_) {
      throw const _CleanupPending();
    }
    return null;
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

  Future<void> accept(({String token, AuthUser user}) result) => _serialize(
    () async {
      try {
        await ref.read(storageProvider).write(StorageKeys.token, result.token);
      } catch (_) {
        throw const AppError('storage');
      }
      if (ref.mounted) state = AsyncData(result.user);
    },
  );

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
    final cleanup = state.error is _CleanupPending;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      cleanup ? () => _removeRevokedToken(ref.read(storageProvider)) : _restore,
    );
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
      final hasToken = token != null && token.isNotEmpty;
      if (hasToken) {
        try {
          // No body. Revoke on the server BEFORE deleting the local credential.
          await ref.read(authRepositoryProvider).logout();
        } on AppError catch (error) {
          // Already-invalid credentials can be removed safely. Network/5xx (or
          // any other failure) must leave both token and current state intact.
          if (error.status != 401) rethrow;
        }
      }
      // Publish sign-out before awaiting storage so private views and their
      // owner-scoped state are cleared even if deletion stalls or fails.
      if (ref.mounted) state = const AsyncData(null);
      if (hasToken) {
        try {
          await _removeRevokedToken(storage);
        } on _CleanupPending catch (error, stack) {
          if (ref.mounted) state = AsyncError(error, stack);
          rethrow;
        }
      }
    }).whenComplete(() => _logoutFuture = null);
  }
}
