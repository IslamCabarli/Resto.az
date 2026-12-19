import '../../../core/api/app_error.dart';
import 'restaurant.dart';

class Review {
  const Review({
    required this.id,
    required this.rating,
    this.userName,
    this.text,
    this.createdAt,
  });
  final int id, rating;
  final String? userName, text;
  final DateTime? createdAt;
  factory Review.fromJson(dynamic value) {
    final j = jsonObject(value);
    final rating = jsonInt(j['rating'], minimum: 1);
    if (rating > 5) throw const AppError('invalid_response');
    final date = optionalText(j['created_at']);
    final createdAt = date == null ? null : DateTime.tryParse(date);
    if (date != null && createdAt == null) {
      throw const AppError('invalid_response');
    }
    return Review(
      id: jsonInt(j['id'], minimum: 1),
      rating: rating,
      userName: optionalText(j['user_name']),
      text: optionalText(j['text']),
      createdAt: createdAt,
    );
  }
}
