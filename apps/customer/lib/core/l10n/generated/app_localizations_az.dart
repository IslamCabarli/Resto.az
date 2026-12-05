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
  String get languageAz => 'Azərbaycan dili';

  @override
  String get languageEn => 'English';

  @override
  String get languageRu => 'Русский';

  @override
  String get phoneHint => '50 123 45 67';
}
