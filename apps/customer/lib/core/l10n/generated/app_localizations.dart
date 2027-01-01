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
  /// **'Resto'**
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

  /// No description provided for @scanTable.
  ///
  /// In az, this message translates to:
  /// **'Masa QR kodunu oxut'**
  String get scanTable;

  /// No description provided for @scanGuide.
  ///
  /// In az, this message translates to:
  /// **'Kameranı masadakı QR koda yönəldin.'**
  String get scanGuide;

  /// No description provided for @scanDenied.
  ///
  /// In az, this message translates to:
  /// **'Kameraya icazə verilməyib. Tətbiqin ayarlarında kamera icazəsini aktiv edib yenidən cəhd edin.'**
  String get scanDenied;

  /// No description provided for @scanCameraError.
  ///
  /// In az, this message translates to:
  /// **'Kamera əlçatan deyil. Yenidən cəhd edin.'**
  String get scanCameraError;

  /// No description provided for @scanInvalid.
  ///
  /// In az, this message translates to:
  /// **'Masa tapılmadı. Masadakı Resto QR kodunu yenidən oxudun.'**
  String get scanInvalid;

  /// No description provided for @scanChecking.
  ///
  /// In az, this message translates to:
  /// **'Masa yoxlanılır…'**
  String get scanChecking;

  /// No description provided for @scanManual.
  ///
  /// In az, this message translates to:
  /// **'Test üçün kod daxil et'**
  String get scanManual;

  /// No description provided for @scanSubmit.
  ///
  /// In az, this message translates to:
  /// **'Masanı yoxla'**
  String get scanSubmit;

  /// No description provided for @scanAgain.
  ///
  /// In az, this message translates to:
  /// **'Kameraya qayıt'**
  String get scanAgain;

  /// No description provided for @cart.
  ///
  /// In az, this message translates to:
  /// **'Səbət'**
  String get cart;

  /// No description provided for @menuEmpty.
  ///
  /// In az, this message translates to:
  /// **'Menyuda hələ yemək yoxdur.'**
  String get menuEmpty;

  /// No description provided for @categoryEmpty.
  ///
  /// In az, this message translates to:
  /// **'Bu bölmədə hələ yemək yoxdur.'**
  String get categoryEmpty;

  /// No description provided for @dishUnavailable.
  ///
  /// In az, this message translates to:
  /// **'Hazırda yoxdur'**
  String get dishUnavailable;

  /// No description provided for @cartEmpty.
  ///
  /// In az, this message translates to:
  /// **'Səbətiniz boşdur.'**
  String get cartEmpty;

  /// No description provided for @dishNote.
  ///
  /// In az, this message translates to:
  /// **'Yemək üçün qeyd'**
  String get dishNote;

  /// No description provided for @dishNoteHint.
  ///
  /// In az, this message translates to:
  /// **'Məsələn: soğansız'**
  String get dishNoteHint;

  /// No description provided for @cartSubtotal.
  ///
  /// In az, this message translates to:
  /// **'Ara cəm'**
  String get cartSubtotal;

  /// No description provided for @cartDiscount.
  ///
  /// In az, this message translates to:
  /// **'Endirim'**
  String get cartDiscount;

  /// No description provided for @cartEstimate.
  ///
  /// In az, this message translates to:
  /// **'Təxmini yekun'**
  String get cartEstimate;

  /// No description provided for @previewNotice.
  ///
  /// In az, this message translates to:
  /// **'Yekun qiymət sifariş yaradılarkən hesablanır.'**
  String get previewNotice;

  /// No description provided for @changeCart.
  ///
  /// In az, this message translates to:
  /// **'Səbət təmizlənsin?'**
  String get changeCart;

  /// No description provided for @changeCartBody.
  ///
  /// In az, this message translates to:
  /// **'Səbət başqa restorana və ya masaya aiddir. Davam etsəniz, əvvəlki yeməklər və qeydlər silinəcək.'**
  String get changeCartBody;

  /// No description provided for @keepCart.
  ///
  /// In az, this message translates to:
  /// **'Səbəti saxla'**
  String get keepCart;

  /// No description provided for @replaceCart.
  ///
  /// In az, this message translates to:
  /// **'Təmizlə və davam et'**
  String get replaceCart;

  /// No description provided for @unboundCart.
  ///
  /// In az, this message translates to:
  /// **'Masa seçilməyib'**
  String get unboundCart;

  /// No description provided for @tableNumber.
  ///
  /// In az, this message translates to:
  /// **'Masa {number}'**
  String tableNumber(int number);

  /// No description provided for @cartCount.
  ///
  /// In az, this message translates to:
  /// **'Səbət ({count})'**
  String cartCount(int count);

  /// No description provided for @increaseDish.
  ///
  /// In az, this message translates to:
  /// **'Əlavə et: {dish}'**
  String increaseDish(String dish);

  /// No description provided for @decreaseDish.
  ///
  /// In az, this message translates to:
  /// **'Birini çıxar: {dish}'**
  String decreaseDish(String dish);

  /// No description provided for @restaurantNumber.
  ///
  /// In az, this message translates to:
  /// **'Restoran №{id}'**
  String restaurantNumber(int id);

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

  /// No description provided for @walletUnavailable.
  ///
  /// In az, this message translates to:
  /// **'Hazırda mobil cüzdanla ödəniş mümkün deyil.'**
  String get walletUnavailable;

  /// No description provided for @simulationInfo.
  ///
  /// In az, this message translates to:
  /// **'Sınaq rejimi. Hesabınızdan pul çıxılmayacaq.'**
  String get simulationInfo;

  /// No description provided for @simulatePayment.
  ///
  /// In az, this message translates to:
  /// **'Ödənişi sınaqdan keçir'**
  String get simulatePayment;

  /// No description provided for @paymentSending.
  ///
  /// In az, this message translates to:
  /// **'Sorğu göndərilir…'**
  String get paymentSending;

  /// No description provided for @paymentPending.
  ///
  /// In az, this message translates to:
  /// **'Ödənişin təsdiqini gözləyirik.'**
  String get paymentPending;

  /// No description provided for @loyaltyError.
  ///
  /// In az, this message translates to:
  /// **'Kupon sayğacını yükləmək mümkün olmadı.'**
  String get loyaltyError;

  /// No description provided for @profileName.
  ///
  /// In az, this message translates to:
  /// **'Adınız'**
  String get profileName;

  /// No description provided for @profileEdit.
  ///
  /// In az, this message translates to:
  /// **'Adı dəyiş'**
  String get profileEdit;

  /// No description provided for @profileSave.
  ///
  /// In az, this message translates to:
  /// **'Yadda saxla'**
  String get profileSave;

  /// No description provided for @profileVisibility.
  ///
  /// In az, this message translates to:
  /// **'Adınız yazdığınız rəylərdə görünəcək.'**
  String get profileVisibility;

  /// No description provided for @orderHistory.
  ///
  /// In az, this message translates to:
  /// **'Sifarişlərim'**
  String get orderHistory;

  /// No description provided for @historyEmpty.
  ///
  /// In az, this message translates to:
  /// **'Hələ sifarişiniz yoxdur.'**
  String get historyEmpty;

  /// No description provided for @pagePrevious.
  ///
  /// In az, this message translates to:
  /// **'Əvvəlki səhifə'**
  String get pagePrevious;

  /// No description provided for @pageNext.
  ///
  /// In az, this message translates to:
  /// **'Növbəti səhifə'**
  String get pageNext;

  /// No description provided for @pageNumber.
  ///
  /// In az, this message translates to:
  /// **'Səhifə {page}'**
  String pageNumber(int page);

  /// No description provided for @loyaltyTitle.
  ///
  /// In az, this message translates to:
  /// **'Kupona doğru'**
  String get loyaltyTitle;

  /// No description provided for @loyaltyMinimum.
  ///
  /// In az, this message translates to:
  /// **'Minimum sifariş məbləği'**
  String get loyaltyMinimum;

  /// No description provided for @reviewWrite.
  ///
  /// In az, this message translates to:
  /// **'Rəy yaz'**
  String get reviewWrite;

  /// No description provided for @reviewPrompt.
  ///
  /// In az, this message translates to:
  /// **'Restoranı qiymətləndirin'**
  String get reviewPrompt;

  /// No description provided for @reviewOptional.
  ///
  /// In az, this message translates to:
  /// **'Şərh (istəyə görə)'**
  String get reviewOptional;

  /// No description provided for @reviewPublic.
  ///
  /// In az, this message translates to:
  /// **'Rəyiniz restoranda adınızla açıq paylaşılacaq.'**
  String get reviewPublic;

  /// No description provided for @reviewSend.
  ///
  /// In az, this message translates to:
  /// **'Rəyi paylaş'**
  String get reviewSend;

  /// No description provided for @reviewPosted.
  ///
  /// In az, this message translates to:
  /// **'Rəyiniz paylaşıldı.'**
  String get reviewPosted;

  /// No description provided for @reviewDenied.
  ///
  /// In az, this message translates to:
  /// **'Bu sifariş üçün rəy qəbul edilmədi. Artıq rəy yazmış ola bilərsiniz.'**
  String get reviewDenied;

  /// No description provided for @reviewStars.
  ///
  /// In az, this message translates to:
  /// **'5 üzərindən {stars} bal'**
  String reviewStars(int stars);

  /// No description provided for @reviewView.
  ///
  /// In az, this message translates to:
  /// **'Restorana bax'**
  String get reviewView;

  /// No description provided for @checkout.
  ///
  /// In az, this message translates to:
  /// **'Sifarişi yoxla'**
  String get checkout;

  /// No description provided for @placeOrder.
  ///
  /// In az, this message translates to:
  /// **'Sifarişi təsdiqlə'**
  String get placeOrder;

  /// No description provided for @checkoutSignIn.
  ///
  /// In az, this message translates to:
  /// **'Sifariş vermək üçün daxil olun.'**
  String get checkoutSignIn;

  /// No description provided for @couponLabel.
  ///
  /// In az, this message translates to:
  /// **'Kupon'**
  String get couponLabel;

  /// No description provided for @couponEmpty.
  ///
  /// In az, this message translates to:
  /// **'Aktiv kupon yoxdur.'**
  String get couponEmpty;

  /// No description provided for @couponNone.
  ///
  /// In az, this message translates to:
  /// **'Kuponsuz'**
  String get couponNone;

  /// No description provided for @couponNumber.
  ///
  /// In az, this message translates to:
  /// **'Kupon №{id}'**
  String couponNumber(int id);

  /// No description provided for @orderTotal.
  ///
  /// In az, this message translates to:
  /// **'Yekun'**
  String get orderTotal;

  /// No description provided for @orderNumber.
  ///
  /// In az, this message translates to:
  /// **'Sifariş №{id}'**
  String orderNumber(int id);

  /// No description provided for @orderCreated.
  ///
  /// In az, this message translates to:
  /// **'Sifariş yaradıldı'**
  String get orderCreated;

  /// No description provided for @orderPaid.
  ///
  /// In az, this message translates to:
  /// **'Ödənildi'**
  String get orderPaid;

  /// No description provided for @orderAccepted.
  ///
  /// In az, this message translates to:
  /// **'Qəbul edildi'**
  String get orderAccepted;

  /// No description provided for @orderPreparing.
  ///
  /// In az, this message translates to:
  /// **'Hazırlanır'**
  String get orderPreparing;

  /// No description provided for @orderReady.
  ///
  /// In az, this message translates to:
  /// **'Hazırdır'**
  String get orderReady;

  /// No description provided for @orderServed.
  ///
  /// In az, this message translates to:
  /// **'Təqdim edildi'**
  String get orderServed;

  /// No description provided for @orderCancelled.
  ///
  /// In az, this message translates to:
  /// **'Ləğv edildi'**
  String get orderCancelled;

  /// No description provided for @cancelOrder.
  ///
  /// In az, this message translates to:
  /// **'Sifarişi ləğv et'**
  String get cancelOrder;

  /// No description provided for @cancelOrderConfirm.
  ///
  /// In az, this message translates to:
  /// **'Sifariş ləğv edilsin? İstifadə edilmiş kupon qaytarılmayacaq.'**
  String get cancelOrderConfirm;

  /// No description provided for @keepOrder.
  ///
  /// In az, this message translates to:
  /// **'Sifarişi saxla'**
  String get keepOrder;

  /// No description provided for @cancelOrderBlocked.
  ///
  /// In az, this message translates to:
  /// **'Ödəniş və ya sifariş statusuna görə ləğv mümkün olmadı.'**
  String get cancelOrderBlocked;

  /// No description provided for @cancelOrderUnknown.
  ///
  /// In az, this message translates to:
  /// **'Ləğv təsdiqlənmədi. Sifarişin vəziyyətini yeniləyin.'**
  String get cancelOrderUnknown;

  /// No description provided for @cancelNotRefund.
  ///
  /// In az, this message translates to:
  /// **'Ləğv pulun qaytarıldığını bildirmir. Ödəniş etmisinizsə, restoranla əlaqə saxlayın.'**
  String get cancelNotRefund;

  /// No description provided for @retryCheckout.
  ///
  /// In az, this message translates to:
  /// **'Eyni sifarişi yenidən göndər'**
  String get retryCheckout;

  /// No description provided for @retryCheckoutHint.
  ///
  /// In az, this message translates to:
  /// **'Cavab alınmadı. Eyni sifarişi yenidən göndərə və ya sifarişlərinizə baxa bilərsiniz. Səbəti dəyişsəniz, bu, yeni sifariş sayılacaq.'**
  String get retryCheckoutHint;

  /// No description provided for @orderRefunded.
  ///
  /// In az, this message translates to:
  /// **'Ödəniş geri qaytarıldı'**
  String get orderRefunded;

  /// No description provided for @orderUnavailable.
  ///
  /// In az, this message translates to:
  /// **'Sifariş tapılmadı.'**
  String get orderUnavailable;

  /// No description provided for @orderUncertain.
  ///
  /// In az, this message translates to:
  /// **'Sifarişin yaradıldığını təsdiqləyə bilmədik. Təkrar sifariş verməzdən əvvəl restoranla dəqiqləşdirin.'**
  String get orderUncertain;

  /// No description provided for @cartItemGone.
  ///
  /// In az, this message translates to:
  /// **'Səbətdəki məhsullardan biri artıq yoxdur. Menyunu yeniləyin. Səbətiniz saxlanıldı.'**
  String get cartItemGone;

  /// No description provided for @orderRejected.
  ///
  /// In az, this message translates to:
  /// **'Yeməkləri, masanı və kuponu yenidən yoxlayın.'**
  String get orderRejected;

  /// No description provided for @orderRefreshError.
  ///
  /// In az, this message translates to:
  /// **'Status yenilənmədi. Son məlumat göstərilir.'**
  String get orderRefreshError;

  /// No description provided for @cartBack.
  ///
  /// In az, this message translates to:
  /// **'Səbətə qayıt'**
  String get cartBack;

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

  /// No description provided for @privacyPolicy.
  ///
  /// In az, this message translates to:
  /// **'Məxfilik siyasəti'**
  String get privacyPolicy;

  /// No description provided for @termsOfUse.
  ///
  /// In az, this message translates to:
  /// **'İstifadə şərtləri'**
  String get termsOfUse;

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

  /// No description provided for @deleteAccount.
  ///
  /// In az, this message translates to:
  /// **'Hesabı sil'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In az, this message translates to:
  /// **'Hesab silinsin?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountInfo.
  ///
  /// In az, this message translates to:
  /// **'Bu əməliyyatı geri qaytarmaq olmur. Telefon nömrəniz, adınız, rəy mətnləri və sifariş qeydləriniz silinəcək. Bütün cihazlarda sessiyalar bağlanacaq. Bal və maliyyə qeydləri saxlanılacaq. Yenidən girişdə əvvəlki tarixçə və kuponlar əlçatan olmayacaq.'**
  String get deleteAccountInfo;

  /// No description provided for @keepAccount.
  ///
  /// In az, this message translates to:
  /// **'Hesabı saxla'**
  String get keepAccount;

  /// No description provided for @accountDeleted.
  ///
  /// In az, this message translates to:
  /// **'Hesab silindi.'**
  String get accountDeleted;

  /// No description provided for @deleteAccountPending.
  ///
  /// In az, this message translates to:
  /// **'Ödənişin və ya xidmətin tamamlanmasını gözləyin.'**
  String get deleteAccountPending;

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

  /// No description provided for @restaurantPhoto.
  ///
  /// In az, this message translates to:
  /// **'Restoran şəkli'**
  String get restaurantPhoto;

  /// No description provided for @restaurantRating.
  ///
  /// In az, this message translates to:
  /// **'★ {rating}'**
  String restaurantRating(String rating);

  /// No description provided for @reviewCount.
  ///
  /// In az, this message translates to:
  /// **'{count} rəy'**
  String reviewCount(int count);

  /// No description provided for @distanceMeters.
  ///
  /// In az, this message translates to:
  /// **'{meters} m'**
  String distanceMeters(int meters);

  /// No description provided for @priceUnavailable.
  ///
  /// In az, this message translates to:
  /// **'Büdcə məlumatı yoxdur'**
  String get priceUnavailable;

  /// No description provided for @perPerson.
  ///
  /// In az, this message translates to:
  /// **'Adambaşı ~{price}'**
  String perPerson(String price);

  /// No description provided for @hasDiscount.
  ///
  /// In az, this message translates to:
  /// **'Endirim var'**
  String get hasDiscount;

  /// No description provided for @filters.
  ///
  /// In az, this message translates to:
  /// **'Filtrlər'**
  String get filters;

  /// No description provided for @close.
  ///
  /// In az, this message translates to:
  /// **'Bağla'**
  String get close;

  /// No description provided for @budgetPerPerson.
  ///
  /// In az, this message translates to:
  /// **'Adambaşı büdcə (AZN)'**
  String get budgetPerPerson;

  /// No description provided for @budgetMin.
  ///
  /// In az, this message translates to:
  /// **'Minimum'**
  String get budgetMin;

  /// No description provided for @budgetMax.
  ///
  /// In az, this message translates to:
  /// **'Maksimum'**
  String get budgetMax;

  /// No description provided for @budgetInvalid.
  ///
  /// In az, this message translates to:
  /// **'Düzgün məbləğ yazın (məsələn, 20,50).'**
  String get budgetInvalid;

  /// No description provided for @budgetRangeInvalid.
  ///
  /// In az, this message translates to:
  /// **'Minimum maksimumdan böyük ola bilməz.'**
  String get budgetRangeInvalid;

  /// No description provided for @cuisine.
  ///
  /// In az, this message translates to:
  /// **'Mətbəx'**
  String get cuisine;

  /// No description provided for @allCuisines.
  ///
  /// In az, this message translates to:
  /// **'Hamısı'**
  String get allCuisines;

  /// No description provided for @cuisineAzerbaijani.
  ///
  /// In az, this message translates to:
  /// **'Azərbaycan'**
  String get cuisineAzerbaijani;

  /// No description provided for @cuisineDemoAzerbaijani.
  ///
  /// In az, this message translates to:
  /// **'Azərbaycan (demo)'**
  String get cuisineDemoAzerbaijani;

  /// No description provided for @cuisineGrill.
  ///
  /// In az, this message translates to:
  /// **'Qril'**
  String get cuisineGrill;

  /// No description provided for @discountsOnly.
  ///
  /// In az, this message translates to:
  /// **'Yalnız endirimli'**
  String get discountsOnly;

  /// No description provided for @sortBy.
  ///
  /// In az, this message translates to:
  /// **'Sıralama'**
  String get sortBy;

  /// No description provided for @sortRating.
  ///
  /// In az, this message translates to:
  /// **'Reytinqə görə'**
  String get sortRating;

  /// No description provided for @sortPriceAsc.
  ///
  /// In az, this message translates to:
  /// **'Ucuzdan bahaya'**
  String get sortPriceAsc;

  /// No description provided for @sortPriceDesc.
  ///
  /// In az, this message translates to:
  /// **'Bahadan ucuza'**
  String get sortPriceDesc;

  /// No description provided for @sortDistance.
  ///
  /// In az, this message translates to:
  /// **'Məsafəyə görə'**
  String get sortDistance;

  /// No description provided for @applyFilters.
  ///
  /// In az, this message translates to:
  /// **'Tətbiq et'**
  String get applyFilters;

  /// No description provided for @resetFilters.
  ///
  /// In az, this message translates to:
  /// **'Filtrləri sıfırla'**
  String get resetFilters;

  /// No description provided for @searchRestaurants.
  ///
  /// In az, this message translates to:
  /// **'Restoran və ya yemək axtar'**
  String get searchRestaurants;

  /// No description provided for @clearSearch.
  ///
  /// In az, this message translates to:
  /// **'Axtarışı təmizlə'**
  String get clearSearch;

  /// No description provided for @nearMe.
  ///
  /// In az, this message translates to:
  /// **'Yaxınımda'**
  String get nearMe;

  /// No description provided for @locationEnabled.
  ///
  /// In az, this message translates to:
  /// **'Məkan aktivdir · söndür'**
  String get locationEnabled;

  /// No description provided for @filtersActive.
  ///
  /// In az, this message translates to:
  /// **'Filtrlər aktivdir'**
  String get filtersActive;

  /// No description provided for @locationDisabled.
  ///
  /// In az, this message translates to:
  /// **'Məkan xidməti sönülüdür. İstəsəniz cihaz ayarlarından aktiv edin.'**
  String get locationDisabled;

  /// No description provided for @locationDenied.
  ///
  /// In az, this message translates to:
  /// **'Məkan icazəsi verilmədi. Restoranlara yenə baxa bilərsiniz.'**
  String get locationDenied;

  /// No description provided for @locationDeniedForever.
  ///
  /// In az, this message translates to:
  /// **'Məkan icazəsini cihazın tətbiq ayarlarından aça bilərsiniz. Baxış açıqdır.'**
  String get locationDeniedForever;

  /// No description provided for @locationUnavailable.
  ///
  /// In az, this message translates to:
  /// **'Məkan tapılmadı. Yenidən cəhd edin və ya məkansız davam edin.'**
  String get locationUnavailable;

  /// No description provided for @locationOptional.
  ///
  /// In az, this message translates to:
  /// **'Məkan paylaşımı istəyə bağlıdır; yalnız yaxınlıqdakı restoranları tapmaq üçündür.'**
  String get locationOptional;

  /// No description provided for @loadingRestaurants.
  ///
  /// In az, this message translates to:
  /// **'Restoranlar yüklənir'**
  String get loadingRestaurants;

  /// No description provided for @noRestaurants.
  ///
  /// In az, this message translates to:
  /// **'Uyğun restoran tapılmadı. Axtarışı və filtrləri dəyişin.'**
  String get noRestaurants;

  /// No description provided for @resetSearch.
  ///
  /// In az, this message translates to:
  /// **'Axtarışı sıfırla'**
  String get resetSearch;

  /// No description provided for @restaurantsFound.
  ///
  /// In az, this message translates to:
  /// **'{count} restoran'**
  String restaurantsFound(int count);

  /// No description provided for @loadMore.
  ///
  /// In az, this message translates to:
  /// **'Daha çox göstər'**
  String get loadMore;

  /// No description provided for @endOfResults.
  ///
  /// In az, this message translates to:
  /// **'Bütün nəticələr göstərildi'**
  String get endOfResults;

  /// No description provided for @loadingRestaurant.
  ///
  /// In az, this message translates to:
  /// **'Restoran yüklənir'**
  String get loadingRestaurant;

  /// No description provided for @restaurantNotFound.
  ///
  /// In az, this message translates to:
  /// **'Restoran tapılmadı.'**
  String get restaurantNotFound;

  /// No description provided for @address.
  ///
  /// In az, this message translates to:
  /// **'Ünvan'**
  String get address;

  /// No description provided for @addressUnavailable.
  ///
  /// In az, this message translates to:
  /// **'Ünvan göstərilməyib.'**
  String get addressUnavailable;

  /// No description provided for @phoneUnavailable.
  ///
  /// In az, this message translates to:
  /// **'Telefon göstərilməyib.'**
  String get phoneUnavailable;

  /// No description provided for @callRestaurant.
  ///
  /// In az, this message translates to:
  /// **'Zəng et'**
  String get callRestaurant;

  /// No description provided for @directions.
  ///
  /// In az, this message translates to:
  /// **'Yol tap'**
  String get directions;

  /// No description provided for @googleMaps.
  ///
  /// In az, this message translates to:
  /// **'Google Maps'**
  String get googleMaps;

  /// No description provided for @waze.
  ///
  /// In az, this message translates to:
  /// **'Waze'**
  String get waze;

  /// No description provided for @coordinatesUnavailable.
  ///
  /// In az, this message translates to:
  /// **'Xəritə üçün koordinatlar yoxdur.'**
  String get coordinatesUnavailable;

  /// No description provided for @viewMenu.
  ///
  /// In az, this message translates to:
  /// **'Menyuya bax'**
  String get viewMenu;

  /// No description provided for @recentReviews.
  ///
  /// In az, this message translates to:
  /// **'Son rəylər'**
  String get recentReviews;

  /// No description provided for @loadingReviews.
  ///
  /// In az, this message translates to:
  /// **'Rəylər yüklənir'**
  String get loadingReviews;

  /// No description provided for @retryReviews.
  ///
  /// In az, this message translates to:
  /// **'Rəyləri yenilə'**
  String get retryReviews;

  /// No description provided for @noReviews.
  ///
  /// In az, this message translates to:
  /// **'Hələ rəy yoxdur.'**
  String get noReviews;

  /// No description provided for @linkUnavailable.
  ///
  /// In az, this message translates to:
  /// **'Keçid açılmadı. Uyğun tətbiq və ya brauzer quraşdırıldığını yoxlayın.'**
  String get linkUnavailable;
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
