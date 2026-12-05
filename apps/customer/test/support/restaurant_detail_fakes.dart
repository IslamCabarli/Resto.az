import 'dart:async';

import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/core/api/app_error.dart';
import 'package:customer/features/restaurants/data/restaurant_detail_repository.dart';
import 'package:customer/features/restaurants/data/restaurant_links.dart';
import 'package:customer/features/restaurants/domain/restaurant.dart';
import 'package:customer/features/restaurants/domain/review.dart';

class FakeRestaurantDetail implements RestaurantDetailRepository {
  Restaurant restaurant = Restaurant(
    id: 1,
    name: 'Dolma House',
    address: 'Nizami 12',
    phone: '+994125551122',
    coordinates: Coordinates(40.3777, 49.892),
    averageMinor: 3500,
    rating: 4.6,
    reviewsCount: 128,
  );
  FutureOr<Restaurant> Function(int)? detailReply;
  FutureOr<List<Review>> Function(int)? reviewsReply;
  int detailCalls = 0, reviewCalls = 0;
  @override
  Future<Restaurant> detail(int id, {CancelToken? cancelToken}) async {
    detailCalls++;
    if (id <= 0) throw const AppError('not_found', status: 404);
    return detailReply == null ? restaurant : await detailReply!(id);
  }

  @override
  Future<List<Review>> recentReviews(int id, {CancelToken? cancelToken}) async {
    reviewCalls++;
    return reviewsReply == null
        ? [
            Review(
              id: 9,
              rating: 5,
              userName: 'Murad',
              text: 'Çox dadlı idi',
              createdAt: DateTime.parse('2027-01-20T20:10:00+04:00'),
            ),
          ]
        : await reviewsReply!(id);
  }
}

class FakeLinkLauncher implements LinkLauncher {
  FakeLinkLauncher([this.reply]);
  FutureOr<bool> Function(Uri, LaunchMode)? reply;
  final calls = <({Uri uri, LaunchMode mode})>[];
  @override
  Future<bool> launch(Uri uri, LaunchMode mode) async {
    calls.add((uri: uri, mode: mode));
    return reply == null ? true : await reply!(uri, mode);
  }
}
