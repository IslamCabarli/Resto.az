// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get title => 'Resto • Kitchen';

  @override
  String get signIn => 'Staff sign-in';

  @override
  String get phone => 'Mobile number';

  @override
  String get send => 'Send code';

  @override
  String get code => '6-digit code';

  @override
  String get verify => 'Sign in';

  @override
  String get change => 'Change number';

  @override
  String get resend => 'Resend code';

  @override
  String wait(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get signOut => 'Sign out';

  @override
  String get retry => 'Try again';

  @override
  String get denied => 'You don’t have access to this restaurant’s orders.';

  @override
  String get sessionError => 'Session expired. Sign in again.';

  @override
  String get failure => 'Could not complete the request.';

  @override
  String get validation => 'Check the phone number or code.';

  @override
  String get limited => 'Please wait before trying again.';

  @override
  String get fresh => 'New';

  @override
  String get preparing => 'Preparing';

  @override
  String get ready => 'Ready';

  @override
  String get accept => 'Accept';

  @override
  String get start => 'Start preparing';

  @override
  String get finish => 'Mark ready';

  @override
  String get serve => 'Mark served';

  @override
  String table(int number) {
    return 'Table $number';
  }

  @override
  String ticket(int id) {
    return 'Order #$id';
  }

  @override
  String venue(int id) {
    return 'Restaurant #$id';
  }

  @override
  String get empty => 'No orders';

  @override
  String newTicket(int number) {
    return 'New order • Table $number';
  }

  @override
  String get live => 'Live';

  @override
  String get polling => 'Live disconnected · 5s refresh';

  @override
  String get stale => 'Refresh failed. Showing the last update.';

  @override
  String get updateError => 'Status not confirmed. Check the order again.';

  @override
  String get refresh => 'Refresh';

  @override
  String get language => 'Language';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get wakeFailed => 'Could not keep the screen awake.';
}
