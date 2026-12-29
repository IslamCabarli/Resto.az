/// Shared infrastructure and contract models for the mobile apps.
library;

export 'src/core/api/api_client.dart';
export 'src/core/api/app_error.dart';
export 'src/core/config/app_config.dart';
export 'src/core/config/mobile_app.dart';
export 'src/core/l10n/locale_controller.dart';
export 'src/core/monitoring/sentry_signal.dart';
export 'src/core/storage/app_storage.dart';
export 'src/core/theme/app_theme.dart';
export 'src/core/utils/money.dart';
export 'src/features/auth/data/auth_repository.dart';
export 'src/features/auth/domain/auth_user.dart';
export 'src/features/auth/domain/phone.dart';
export 'src/features/auth/presentation/az_phone_formatter.dart';
export 'src/features/auth/presentation/otp_controller.dart';
export 'src/features/auth/presentation/session_controller.dart';
export 'src/features/menu/domain/menu.dart';
export 'src/features/menu/domain/table.dart';
export 'src/features/orders/domain/order.dart';
export 'src/features/profile/data/profile_repository.dart';
export 'src/features/profile/domain/loyalty.dart';
export 'src/features/restaurants/domain/restaurant.dart';
export 'src/features/restaurants/domain/review.dart';
