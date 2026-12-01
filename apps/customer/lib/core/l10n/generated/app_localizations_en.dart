// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Resto.az';

  @override
  String get welcomeTitle => 'Discover the taste of Baku';

  @override
  String get welcomeBody =>
      'Find a restaurant, scan your table QR code and order with ease.';

  @override
  String get language => 'Language';

  @override
  String get signIn => 'Sign in';

  @override
  String get guestNotice => 'Browse restaurants without signing in.';

  @override
  String get profile => 'Profile';

  @override
  String get verifyCode => 'Verify code';

  @override
  String get restaurant => 'Restaurant';

  @override
  String get menu => 'Menu';

  @override
  String get cart => 'Cart';

  @override
  String get payment => 'Payment';

  @override
  String get orderStatus => 'Order status';

  @override
  String get comingSoon => 'This section will be built in the next phase.';

  @override
  String get pageNotFound => 'Page not found';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNetwork => 'Check your internet connection and try again.';

  @override
  String get errorStorage =>
      'Could not save data on this device. Please try again.';

  @override
  String get errorSession => 'Your session expired. Please sign in again.';

  @override
  String get errorRateLimit => 'Too many attempts. Please try again later.';

  @override
  String get errorValidation => 'Check the information you entered.';

  @override
  String get languageAz => 'Azərbaycan dili';

  @override
  String get languageEn => 'English';

  @override
  String get languageRu => 'Русский';

  @override
  String get phoneHint => '50 123 45 67';
}
