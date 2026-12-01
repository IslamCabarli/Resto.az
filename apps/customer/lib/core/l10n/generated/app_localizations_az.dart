// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Azerbaijani (`az`).
class AppLocalizationsAz extends AppLocalizations {
  AppLocalizationsAz([String locale = 'az']) : super(locale);

  @override
  String get appName => 'Resto.az';

  @override
  String get welcomeTitle => 'Bakının dadını kəşf et';

  @override
  String get welcomeBody =>
      'Restoran tap, masanın QR kodunu oxut və rahat sifariş et.';

  @override
  String get language => 'Dil';

  @override
  String get signIn => 'Daxil ol';

  @override
  String get guestNotice => 'Restoranlara baxmaq üçün giriş lazım deyil.';

  @override
  String get profile => 'Profil';

  @override
  String get verifyCode => 'Kodu təsdiqlə';

  @override
  String get restaurant => 'Restoran';

  @override
  String get menu => 'Menyu';

  @override
  String get cart => 'Səbət';

  @override
  String get payment => 'Ödəniş';

  @override
  String get orderStatus => 'Sifarişin vəziyyəti';

  @override
  String get comingSoon => 'Bu bölmə növbəti mərhələdə hazırlanacaq.';

  @override
  String get pageNotFound => 'Səhifə tapılmadı';

  @override
  String get errorGeneric => 'Nəsə alınmadı. Yenidən cəhd edin.';

  @override
  String get errorNetwork =>
      'İnternet bağlantısını yoxlayıb yenidən cəhd edin.';

  @override
  String get errorStorage => 'Cihazda məlumat saxlanılmadı. Yenidən cəhd edin.';

  @override
  String get errorSession => 'Sessiya bitib. Yenidən daxil olun.';

  @override
  String get errorRateLimit =>
      'Çox cəhd etdiniz. Bir az sonra yenidən yoxlayın.';

  @override
  String get errorValidation => 'Daxil etdiyiniz məlumatı yoxlayın.';

  @override
  String get phoneTitle => 'Telefon nömrəniz';

  @override
  String get phoneBody => 'Giriş üçün sizə SMS təsdiq kodu göndərəcəyik.';

  @override
  String get phoneLabel => 'Telefon nömrəsi';

  @override
  String get phoneInvalid => '9 rəqəmli Azərbaycan nömrəsi daxil edin.';

  @override
  String get sendCode => 'Kod göndər';

  @override
  String get continueGuest => 'Qonaq kimi davam et';

  @override
  String get pleaseWait => 'Gözləyin…';

  @override
  String get otpTitle => 'SMS kodunu daxil edin';

  @override
  String codeSentTo(String phone) {
    return 'Kod $phone nömrəsinə göndərildi.';
  }

  @override
  String get codeLabel => '6 rəqəmli kod';

  @override
  String get codeInvalid => '6 rəqəmli kod daxil edin.';

  @override
  String resendIn(int seconds) {
    return 'Yenidən göndər: $seconds san.';
  }

  @override
  String get resendCode => 'Kodu yenidən göndər';

  @override
  String get changePhone => 'Nömrəni dəyiş';

  @override
  String get retry => 'Yenidən cəhd et';

  @override
  String get logout => 'Çıxış';

  @override
  String get guestName => 'Qonaq';

  @override
  String get backHome => 'Ana səhifə';

  @override
  String get languageAz => 'Azərbaycan dili';

  @override
  String get languageEn => 'English';

  @override
  String get languageRu => 'Русский';

  @override
  String get phoneHint => '50 123 45 67';
}
