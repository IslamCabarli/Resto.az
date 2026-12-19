# resto_core

Private Flutter package shared by Resto mobile apps. Add a local path dependency from each app (../../packages/resto_core) and import package:resto_core/resto_core.dart, not files under lib/src. Each application has its own ProviderScope, secure-storage sandbox and session; never copy bearer tokens between apps.

- AppConfig, ApiClient, AppError and separate public / authenticated Dio providers. Public discovery must never use the authenticated client. Keep release HTTPS checks and the debug-only discovery override.
- AppStorage, locale selection, phone formatter / validation, AuthRepository, OTP and session controllers. The app supplies its localized text, router, role-specific authorization and logout UI. A valid login by itself does not authorize staff access.
- CustomerOrder is the single contract model for both customers and kitchen staff; use CustomerOrder.fromJson on an Order object without the data envelope. MenuTable holds only restaurant ID, table ID and number. Money fields are integer qəpik; use formatMoney, never floating-point totals.
- Restaurant, menu, reviews, profile/loyalty and AppTheme are shared. Screens, cart state, QR scanner, navigation and payment simulation stay in apps/customer. No dependency from this package to either app.

Run flutter pub get --enforce-lockfile, flutter analyze --no-pub and flutter test --no-pub in this directory, then run the consumer suites from their app directories. The standalone lock is for package development, not a replacement for each app's lock.
