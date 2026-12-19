import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resto_core/resto_core.dart';

final menuProvider = FutureProvider.autoDispose.family<List<MenuCategory>, int>(
  (ref, id) async {
    if (id <= 0) throw const AppError('not_found', status: 404);
    ref.watch(localeProvider);
    final cancel = CancelToken();
    ref.onDispose(cancel.cancel);
    final response = await ref
        .watch(publicApiClientProvider)
        .request(
          'restaurants/$id/menu',
          authenticated: false,
          cancelToken: cancel,
        );
    return MenuCategory.parse(id, response);
  },
  retry: (_, _) => null,
);
