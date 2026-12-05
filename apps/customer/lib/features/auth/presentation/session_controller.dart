import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_error.dart';
import '../../../core/storage/app_storage.dart';
import '../data/auth_repository.dart';
import '../domain/auth_user.dart';

final sessionProvider = AsyncNotifierProvider<SessionController, AuthUser?>(
  SessionController.new,
  retry: (_, _) => null,
);

class SessionController extends AsyncNotifier<AuthUser?> {
  Future<void> _tail = Future<void>.value();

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

  // Serialize secure-storage changes so a late login cannot overwrite logout.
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

  Future<void> retry() => _serialize(() async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(_restore);
    if (ref.mounted) state = result;
  });

  Future<void> logout() => _serialize(() async {
    try {
      await ref.read(storageProvider).delete(StorageKeys.token);
    } catch (_) {
      throw const AppError('storage');
    }
    if (ref.mounted) state = const AsyncData(null);
    // No revoke endpoint exists in v0: only this device session is cleared.
  });
}
