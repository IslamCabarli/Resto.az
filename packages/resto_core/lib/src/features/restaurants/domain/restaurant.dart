import '../../../core/api/app_error.dart';

Map<String, dynamic> jsonObject(dynamic value) {
  if (value is! Map<String, dynamic>) throw const AppError('invalid_response');
  return value;
}

int jsonInt(dynamic value, {int minimum = 0}) {
  if (value is! int || value < minimum) {
    throw const AppError('invalid_response');
  }
  return value;
}

String? optionalText(dynamic value) {
  if (value == null) return null;
  if (value is! String) throw const AppError('invalid_response');
  return value.trim().isEmpty ? null : value;
}

class Coordinates {
  Coordinates(this.latitude, this.longitude) {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) {
      throw const AppError('invalid_response');
    }
  }
  final double latitude;
  final double longitude;
}

class Restaurant {
  const Restaurant({
    required this.id,
    this.name,
    this.description,
    this.address,
    this.phone,
    this.coordinates,
    this.cuisines = const [],
    this.averageMinor,
    this.rating,
    this.reviewsCount,
    this.hasDiscounts = false,
    this.imageUrl,
    this.distanceM,
  });
  final int id;
  final String? name, description, address, phone, imageUrl;
  final Coordinates? coordinates;
  final List<String> cuisines;
  final int? averageMinor, reviewsCount, distanceM;
  final double? rating;
  final bool hasDiscounts;

  factory Restaurant.fromJson(dynamic value) {
    final j = jsonObject(value);
    Coordinates? coordinates;
    if (j['lat'] != null && j['lng'] != null) {
      if (j['lat'] is! num || j['lng'] is! num) {
        throw const AppError('invalid_response');
      }
      coordinates = Coordinates(
        (j['lat'] as num).toDouble(),
        (j['lng'] as num).toDouble(),
      );
    }
    double? rating;
    if (j['rating'] != null) {
      if (j['rating'] is! num) throw const AppError('invalid_response');
      rating = (j['rating'] as num).toDouble();
      if (!rating.isFinite || rating < 0 || rating > 5) {
        throw const AppError('invalid_response');
      }
    }
    final cuisines = j['cuisines'];
    if (cuisines != null &&
        (cuisines is! List || cuisines.any((v) => v is! String))) {
      throw const AppError('invalid_response');
    }
    if (j['has_discounts'] != null && j['has_discounts'] is! bool) {
      throw const AppError('invalid_response');
    }
    return Restaurant(
      id: jsonInt(j['id'], minimum: 1),
      name: optionalText(j['name']),
      description: optionalText(j['description']),
      address: optionalText(j['address']),
      phone: optionalText(j['phone']),
      coordinates: coordinates,
      cuisines: List.unmodifiable((cuisines as List? ?? []).cast<String>()),
      averageMinor: j['avg_price_per_person_minor'] == null
          ? null
          : jsonInt(j['avg_price_per_person_minor']),
      rating: rating,
      reviewsCount: j['reviews_count'] == null
          ? null
          : jsonInt(j['reviews_count']),
      hasDiscounts: j['has_discounts'] == true,
      imageUrl: optionalText(j['cover_image_url']),
      distanceM: j['distance_m'] == null ? null : jsonInt(j['distance_m']),
    );
  }
}

class PageMeta {
  const PageMeta({
    required this.page,
    required this.perPage,
    required this.total,
  });
  final int page, perPage, total;
  factory PageMeta.fromJson(dynamic value) {
    final j = jsonObject(value);
    return PageMeta(
      page: jsonInt(j['page'], minimum: 1),
      perPage: jsonInt(j['per_page'], minimum: 1),
      total: jsonInt(j['total']),
    );
  }
  bool get hasMore => page * perPage < total;
}

class RestaurantPage {
  const RestaurantPage(this.items, this.meta);
  final List<Restaurant> items;
  final PageMeta meta;
}
