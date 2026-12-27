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

  /// No description provided for @title.
  ///
  /// In az, this message translates to:
  /// **'Resto • Mətbəx'**
  String get title;

  /// No description provided for @signIn.
  ///
  /// In az, this message translates to:
  /// **'Əməkdaş girişi'**
  String get signIn;

  /// No description provided for @phone.
  ///
  /// In az, this message translates to:
  /// **'Mobil nömrə'**
  String get phone;

  /// No description provided for @send.
  ///
  /// In az, this message translates to:
  /// **'Kod göndər'**
  String get send;

  /// No description provided for @code.
  ///
  /// In az, this message translates to:
  /// **'6 rəqəmli kod'**
  String get code;

  /// No description provided for @verify.
  ///
  /// In az, this message translates to:
  /// **'Daxil ol'**
  String get verify;

  /// No description provided for @change.
  ///
  /// In az, this message translates to:
  /// **'Nömrəni dəyiş'**
  String get change;

  /// No description provided for @resend.
  ///
  /// In az, this message translates to:
  /// **'Yenidən göndər'**
  String get resend;

  /// No description provided for @wait.
  ///
  /// In az, this message translates to:
  /// **'{seconds} san. sonra yenidən göndər'**
  String wait(int seconds);

  /// No description provided for @signOut.
  ///
  /// In az, this message translates to:
  /// **'Çıxış'**
  String get signOut;

  /// No description provided for @retry.
  ///
  /// In az, this message translates to:
  /// **'Yenidən cəhd et'**
  String get retry;

  /// No description provided for @retryCheckout.
  ///
  /// In az, this message translates to:
  /// **'Yenidən göndər'**
  String get retryCheckout;

  /// No description provided for @retryCheckoutHint.
  ///
  /// In az, this message translates to:
  /// **'Təsdiq alınmadı. Eyni sifarişi yenidən göndərə və ya sifarişlərinizə baxa bilərsiniz. Səbəti dəyişsəniz, bu, yeni sifariş sayılacaq.'**
  String get retryCheckoutHint;

  /// No description provided for @retryReviews.
  ///
  /// In az, this message translates to:
  /// **'Rəyləri yenilə'**
  String get retryReviews;

  /// No description provided for @denied.
  ///
  /// In az, this message translates to:
  /// **'Bu restoranın sifarişlərinə girişiniz yoxdur.'**
  String get denied;

  /// No description provided for @sessionError.
  ///
  /// In az, this message translates to:
  /// **'Sessiya bitib. Yenidən daxil olun.'**
  String get sessionError;

  /// No description provided for @failure.
  ///
  /// In az, this message translates to:
  /// **'Sorğunu tamamlamaq mümkün olmadı.'**
  String get failure;

  /// No description provided for @validation.
  ///
  /// In az, this message translates to:
  /// **'Nömrəni və ya kodu yoxlayın.'**
  String get validation;

  /// No description provided for @limited.
  ///
  /// In az, this message translates to:
  /// **'Bir qədər gözləyib yenidən cəhd edin.'**
  String get limited;

  /// No description provided for @fresh.
  ///
  /// In az, this message translates to:
  /// **'Yeni'**
  String get fresh;

  /// No description provided for @preparing.
  ///
  /// In az, this message translates to:
  /// **'Hazırlanır'**
  String get preparing;

  /// No description provided for @ready.
  ///
  /// In az, this message translates to:
  /// **'Hazır'**
  String get ready;

  /// No description provided for @accept.
  ///
  /// In az, this message translates to:
  /// **'Qəbul et'**
  String get accept;

  /// No description provided for @start.
  ///
  /// In az, this message translates to:
  /// **'Hazırlamağa başla'**
  String get start;

  /// No description provided for @finish.
  ///
  /// In az, this message translates to:
  /// **'Hazırdır'**
  String get finish;

  /// No description provided for @serve.
  ///
  /// In az, this message translates to:
  /// **'Təhvil ver'**
  String get serve;

  /// No description provided for @table.
  ///
  /// In az, this message translates to:
  /// **'Masa {number}'**
  String table(int number);

  /// No description provided for @ticket.
  ///
  /// In az, this message translates to:
  /// **'Sifariş №{id}'**
  String ticket(int id);

  /// No description provided for @venue.
  ///
  /// In az, this message translates to:
  /// **'Restoran №{id}'**
  String venue(int id);

  /// No description provided for @empty.
  ///
  /// In az, this message translates to:
  /// **'Sifariş yoxdur'**
  String get empty;

  /// No description provided for @newTicket.
  ///
  /// In az, this message translates to:
  /// **'Yeni sifariş • Masa {number}'**
  String newTicket(int number);

  /// No description provided for @live.
  ///
  /// In az, this message translates to:
  /// **'Canlı'**
  String get live;

  /// No description provided for @polling.
  ///
  /// In az, this message translates to:
  /// **'Canlı bağlantı yoxdur · 5 san. yeniləmə'**
  String get polling;

  /// No description provided for @stale.
  ///
  /// In az, this message translates to:
  /// **'Yeniləmə alınmadı. Son məlumat göstərilir.'**
  String get stale;

  /// No description provided for @updateError.
  ///
  /// In az, this message translates to:
  /// **'Status dəyişmədi. Sifarişi yenidən yoxlayın.'**
  String get updateError;

  /// No description provided for @refresh.
  ///
  /// In az, this message translates to:
  /// **'Yenilə'**
  String get refresh;

  /// No description provided for @language.
  ///
  /// In az, this message translates to:
  /// **'Dil'**
  String get language;

  /// No description provided for @dismiss.
  ///
  /// In az, this message translates to:
  /// **'Bağla'**
  String get dismiss;

  /// No description provided for @menu.
  ///
  /// In az, this message translates to:
  /// **'Menyu'**
  String get menu;

  /// No description provided for @ordersTab.
  ///
  /// In az, this message translates to:
  /// **'Sifarişlər'**
  String get ordersTab;

  /// No description provided for @inStock.
  ///
  /// In az, this message translates to:
  /// **'Var'**
  String get inStock;

  /// No description provided for @soldOut.
  ///
  /// In az, this message translates to:
  /// **'Qurtarıb'**
  String get soldOut;

  /// No description provided for @newItem.
  ///
  /// In az, this message translates to:
  /// **'Yeni məhsul'**
  String get newItem;

  /// No description provided for @editItem.
  ///
  /// In az, this message translates to:
  /// **'Dəyiş'**
  String get editItem;

  /// No description provided for @archiveItem.
  ///
  /// In az, this message translates to:
  /// **'Arxivlə'**
  String get archiveItem;

  /// No description provided for @archivedItem.
  ///
  /// In az, this message translates to:
  /// **'Arxivdə'**
  String get archivedItem;

  /// No description provided for @archivePrompt.
  ///
  /// In az, this message translates to:
  /// **'Məhsulu arxivə köçürək? Müştərilər onu görməyəcək. Köhnə sifarişlər dəyişməyəcək.'**
  String get archivePrompt;

  /// No description provided for @menuCancel.
  ///
  /// In az, this message translates to:
  /// **'Ləğv et'**
  String get menuCancel;

  /// No description provided for @saveItem.
  ///
  /// In az, this message translates to:
  /// **'Yadda saxla'**
  String get saveItem;

  /// No description provided for @dishName.
  ///
  /// In az, this message translates to:
  /// **'Ad'**
  String get dishName;

  /// No description provided for @dishDescription.
  ///
  /// In az, this message translates to:
  /// **'Təsvir'**
  String get dishDescription;

  /// No description provided for @dishPrice.
  ///
  /// In az, this message translates to:
  /// **'Qiymət (₼)'**
  String get dishPrice;

  /// No description provided for @salePercent.
  ///
  /// In az, this message translates to:
  /// **'Endirim (%)'**
  String get salePercent;

  /// No description provided for @saleHint.
  ///
  /// In az, this message translates to:
  /// **'1–90. Aktiv endirimi silmək üçün boş saxlayın.'**
  String get saleHint;

  /// No description provided for @requiredAz.
  ///
  /// In az, this message translates to:
  /// **'Azərbaycanca ad tələb olunur.'**
  String get requiredAz;

  /// No description provided for @menuInvalid.
  ///
  /// In az, this message translates to:
  /// **'Adı, qiyməti və endirimi yoxlayın. Təsvir üçün həmin dildə ad yazın.'**
  String get menuInvalid;

  /// No description provided for @menuChanged.
  ///
  /// In az, this message translates to:
  /// **'Məhsul dəyişib. Menyunu yeniləyin və yeni qiyməti yoxlayın.'**
  String get menuChanged;

  /// No description provided for @menuForbidden.
  ///
  /// In az, this message translates to:
  /// **'Bu əməliyyata icazəniz yoxdur. Menyunu yeniləyin.'**
  String get menuForbidden;

  /// No description provided for @menuOffline.
  ///
  /// In az, this message translates to:
  /// **'Menyuya qoşulmaq olmadı. Şəbəkəni yoxlayıb yeniləyin.'**
  String get menuOffline;

  /// No description provided for @menuUnsure.
  ///
  /// In az, this message translates to:
  /// **'Dəyişiklik təsdiqlənmədi. Yenidən cəhd etməzdən əvvəl menyunu yeniləyin.'**
  String get menuUnsure;

  /// No description provided for @menuEmpty.
  ///
  /// In az, this message translates to:
  /// **'Menyu kateqoriyası yoxdur.'**
  String get menuEmpty;

  /// No description provided for @menuSaved.
  ///
  /// In az, this message translates to:
  /// **'Dəyişiklik yadda saxlanıldı.'**
  String get menuSaved;

  /// No description provided for @wakeFailed.
  ///
  /// In az, this message translates to:
  /// **'Ekranı açıq saxlamaq mümkün olmadı.'**
  String get wakeFailed;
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
