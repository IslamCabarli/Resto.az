// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Azerbaijani (`az`).
class AppLocalizationsAz extends AppLocalizations {
  AppLocalizationsAz([String locale = 'az']) : super(locale);

  @override
  String get title => 'Resto • Mətbəx';

  @override
  String get signIn => 'Əməkdaş girişi';

  @override
  String get phone => 'Mobil nömrə';

  @override
  String get send => 'Kod göndər';

  @override
  String get code => '6 rəqəmli kod';

  @override
  String get verify => 'Daxil ol';

  @override
  String get change => 'Nömrəni dəyiş';

  @override
  String get resend => 'Yenidən göndər';

  @override
  String wait(int seconds) {
    return '$seconds san. sonra yenidən göndər';
  }

  @override
  String get signOut => 'Çıxış';

  @override
  String get retry => 'Yenidən cəhd et';

  @override
  String get denied => 'Bu restoranın sifarişlərinə girişiniz yoxdur.';

  @override
  String get sessionError => 'Sessiya bitib. Yenidən daxil olun.';

  @override
  String get failure => 'Sorğunu tamamlamaq mümkün olmadı.';

  @override
  String get validation => 'Nömrəni və ya kodu yoxlayın.';

  @override
  String get limited => 'Bir qədər gözləyib yenidən cəhd edin.';

  @override
  String get fresh => 'Yeni';

  @override
  String get preparing => 'Hazırlanır';

  @override
  String get ready => 'Hazır';

  @override
  String get accept => 'Qəbul et';

  @override
  String get start => 'Hazırlamağa başla';

  @override
  String get finish => 'Hazırdır';

  @override
  String get serve => 'Təhvil ver';

  @override
  String table(int number) {
    return 'Masa $number';
  }

  @override
  String ticket(int id) {
    return 'Sifariş №$id';
  }

  @override
  String venue(int id) {
    return 'Restoran №$id';
  }

  @override
  String get empty => 'Sifariş yoxdur';

  @override
  String newTicket(int number) {
    return 'Yeni sifariş • Masa $number';
  }

  @override
  String get live => 'Canlı';

  @override
  String get polling => 'Canlı bağlantı yoxdur · 5 san. yeniləmə';

  @override
  String get stale => 'Yeniləmə alınmadı. Son məlumat göstərilir.';

  @override
  String get updateError => 'Status dəyişmədi. Sifarişi yenidən yoxlayın.';

  @override
  String get refresh => 'Yenilə';

  @override
  String get language => 'Dil';

  @override
  String get dismiss => 'Bağla';

  @override
  String get wakeFailed => 'Ekranı açıq saxlamaq mümkün olmadı.';
}
