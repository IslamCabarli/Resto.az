import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_az.dart';
import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('az'),
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @appName.
  ///
  /// In az, this message translates to:
  /// **'Resto.az'**
  String get appName;

  /// No description provided for @welcomeTitle.
  ///
  /// In az, this message translates to:
  /// **'Bakının dadını kəşf et'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In az, this message translates to:
  /// **'Restoran tap, masanın QR kodunu oxut və rahat sifariş et.'**
  String get welcomeBody;

  /// No description provided for @language.
  ///
  /// In az, this message translates to:
  /// **'Dil'**
  String get language;

  /// No description provided for @signIn.
  ///
  /// In az, this message translates to:
  /// **'Daxil ol'**
  String get signIn;

  /// No description provided for @guestNotice.
  ///
  /// In az, this message translates to:
  /// **'Restoranlara baxmaq üçün giriş lazım deyil.'**
  String get guestNotice;

  /// No description provided for @profile.
  ///
  /// In az, this message translates to:
  /// **'Profil'**
  String get profile;

  /// No description provided for @verifyCode.
  ///
  /// In az, this message translates to:
  /// **'Kodu təsdiqlə'**
  String get verifyCode;

  /// No description provided for @restaurant.
  ///
  /// In az, this message translates to:
  /// **'Restoran'**
  String get restaurant;

  /// No description provided for @menu.
  ///
  /// In az, this message translates to:
  /// **'Menyu'**
  String get menu;

  /// No description provided for @cart.
  ///
  /// In az, this message translates to:
  /// **'Səbət'**
  String get cart;

  /// No description provided for @payment.
  ///
  /// In az, this message translates to:
  /// **'Ödəniş'**
  String get payment;

  /// No description provided for @orderStatus.
  ///
  /// In az, this message translates to:
  /// **'Sifarişin vəziyyəti'**
  String get orderStatus;

  /// No description provided for @comingSoon.
  ///
  /// In az, this message translates to:
  /// **'Bu bölmə növbəti mərhələdə hazırlanacaq.'**
  String get comingSoon;

  /// No description provided for @pageNotFound.
  ///
  /// In az, this message translates to:
  /// **'Səhifə tapılmadı'**
  String get pageNotFound;

  /// No description provided for @errorGeneric.
  ///
  /// In az, this message translates to:
  /// **'Nəsə alınmadı. Yenidən cəhd edin.'**
  String get errorGeneric;

  /// No description provided for @errorNetwork.
  ///
  /// In az, this message translates to:
  /// **'İnternet bağlantısını yoxlayıb yenidən cəhd edin.'**
  String get errorNetwork;

  /// No description provided for @errorStorage.
  ///
  /// In az, this message translates to:
  /// **'Cihazda məlumat saxlanılmadı. Yenidən cəhd edin.'**
  String get errorStorage;

  /// No description provided for @errorSession.
  ///
  /// In az, this message translates to:
  /// **'Sessiya bitib. Yenidən daxil olun.'**
  String get errorSession;

  /// No description provided for @errorRateLimit.
  ///
  /// In az, this message translates to:
  /// **'Çox cəhd etdiniz. Bir az sonra yenidən yoxlayın.'**
  String get errorRateLimit;

  /// No description provided for @errorValidation.
  ///
  /// In az, this message translates to:
  /// **'Daxil etdiyiniz məlumatı yoxlayın.'**
  String get errorValidation;

  /// No description provided for @phoneTitle.
  ///
  /// In az, this message translates to:
  /// **'Telefon nömrəniz'**
  String get phoneTitle;

  /// No description provided for @phoneBody.
  ///
  /// In az, this message translates to:
  /// **'Giriş üçün sizə SMS təsdiq kodu göndərəcəyik.'**
  String get phoneBody;

  /// No description provided for @phoneLabel.
  ///
  /// In az, this message translates to:
  /// **'Telefon nömrəsi'**
  String get phoneLabel;

  /// No description provided for @phoneInvalid.
  ///
  /// In az, this message translates to:
  /// **'9 rəqəmli Azərbaycan nömrəsi daxil edin.'**
  String get phoneInvalid;

  /// No description provided for @sendCode.
  ///
  /// In az, this message translates to:
  /// **'Kod göndər'**
  String get sendCode;

  /// No description provided for @continueGuest.
  ///
  /// In az, this message translates to:
  /// **'Qonaq kimi davam et'**
  String get continueGuest;

  /// No description provided for @pleaseWait.
  ///
  /// In az, this message translates to:
  /// **'Gözləyin…'**
  String get pleaseWait;

  /// No description provided for @otpTitle.
  ///
  /// In az, this message translates to:
  /// **'SMS kodunu daxil edin'**
  String get otpTitle;

  /// No description provided for @codeSentTo.
  ///
  /// In az, this message translates to:
  /// **'Kod {phone} nömrəsinə göndərildi.'**
  String codeSentTo(String phone);

  /// No description provided for @codeLabel.
  ///
  /// In az, this message translates to:
  /// **'6 rəqəmli kod'**
  String get codeLabel;

  /// No description provided for @codeInvalid.
  ///
  /// In az, this message translates to:
  /// **'6 rəqəmli kod daxil edin.'**
  String get codeInvalid;

  /// No description provided for @resendIn.
  ///
  /// In az, this message translates to:
  /// **'Yenidən göndər: {seconds} san.'**
  String resendIn(int seconds);

  /// No description provided for @resendCode.
  ///
  /// In az, this message translates to:
  /// **'Kodu yenidən göndər'**
  String get resendCode;

  /// No description provided for @changePhone.
  ///
  /// In az, this message translates to:
  /// **'Nömrəni dəyiş'**
  String get changePhone;

  /// No description provided for @retry.
  ///
  /// In az, this message translates to:
  /// **'Yenidən cəhd et'**
  String get retry;

  /// No description provided for @logout.
  ///
  /// In az, this message translates to:
  /// **'Çıxış'**
  String get logout;

  /// No description provided for @guestName.
  ///
  /// In az, this message translates to:
  /// **'Qonaq'**
  String get guestName;

  /// No description provided for @backHome.
  ///
  /// In az, this message translates to:
  /// **'Ana səhifə'**
  String get backHome;

  /// No description provided for @languageAz.
  ///
  /// In az, this message translates to:
  /// **'Azərbaycan dili'**
  String get languageAz;

  /// No description provided for @languageEn.
  ///
  /// In az, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @languageRu.
  ///
  /// In az, this message translates to:
  /// **'Русский'**
  String get languageRu;

  /// No description provided for @phoneHint.
  ///
  /// In az, this message translates to:
  /// **'50 123 45 67'**
  String get phoneHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['az', 'en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'az':
      return AppLocalizationsAz();
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
