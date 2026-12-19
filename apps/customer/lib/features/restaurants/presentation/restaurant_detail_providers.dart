import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resto_core/resto_core.dart';

import '../data/restaurant_detail_repository.dart';

final restaurantDetailProvider = FutureProvider.autoDispose
    .family<Restaurant, int>((ref, id) {
      ref.watch(localeProvider);
      final cancel = CancelToken();
      ref.onDispose(cancel.cancel);
      return ref
          .watch(restaurantDetailRepositoryProvider)
          .detail(id, cancelToken: cancel);
    }, retry: (_, _) => null);
final restaurantReviewsProvider = FutureProvider.autoDispose
    .family<List<Review>, int>((ref, id) {
      ref.watch(localeProvider);
      final cancel = CancelToken();
      ref.onDispose(cancel.cancel);
      return ref
          .watch(restaurantDetailRepositoryProvider)
          .recentReviews(id, cancelToken: cancel);
    }, retry: (_, _) => null);
