import '../../../core/api/app_error.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.phone,
    required this.locale,
    required this.role,
    this.name,
    this.restaurantId,
  });
  final int id;
  final String phone;
  final String? name;
  final String locale;
  final String role;
  final int? restaurantId;

  factory AuthUser.fromJson(dynamic value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! int ||
        (value['id'] as int) <= 0 ||
        value['phone'] is! String ||
        !['az', 'en', 'ru'].contains(value['locale']) ||
        !['guest', 'staff', 'admin'].contains(value['role']) ||
        (value['name'] != null && value['name'] is! String) ||
        (value['restaurant_id'] != null && value['restaurant_id'] is! int)) {
      throw const AppError('invalid_response');
    }
    return AuthUser(
      id: value['id'] as int,
      phone: value['phone'] as String,
      name: value['name'] as String?,
      locale: value['locale'] as String,
      role: value['role'] as String,
      restaurantId: value['restaurant_id'] as int?,
    );
  }
}
