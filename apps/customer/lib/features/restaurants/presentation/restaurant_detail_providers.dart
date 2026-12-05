import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_controller.dart';
import '../data/restaurant_detail_repository.dart';
import '../domain/restaurant.dart';
import '../domain/review.dart';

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
