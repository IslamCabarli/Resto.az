// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'Resto.az';

  @override
  String get welcomeTitle => 'Откройте вкус Баку';

  @override
  String get welcomeBody =>
      'Найдите ресторан, сканируйте QR-код стола и заказывайте с удобством.';

  @override
  String get language => 'Язык';

  @override
  String get signIn => 'Войти';

  @override
  String get guestNotice => 'Просматривайте рестораны без входа.';

  @override
  String get profile => 'Профиль';

  @override
  String get verifyCode => 'Подтвердить код';

  @override
  String get restaurant => 'Ресторан';

  @override
  String get menu => 'Меню';

  @override
  String get cart => 'Корзина';

  @override
  String get payment => 'Оплата';

  @override
  String get orderStatus => 'Статус заказа';

  @override
  String get comingSoon => 'Этот раздел появится на следующем этапе.';

  @override
  String get pageNotFound => 'Страница не найдена';

  @override
  String get errorGeneric => 'Что-то пошло не так. Попробуйте ещё раз.';

  @override
  String get errorNetwork =>
      'Проверьте подключение к интернету и повторите попытку.';

  @override
  String get errorStorage =>
      'Не удалось сохранить данные на устройстве. Попробуйте ещё раз.';

  @override
  String get errorSession => 'Сессия истекла. Войдите снова.';

  @override
  String get errorRateLimit => 'Слишком много попыток. Попробуйте позже.';

  @override
  String get errorValidation => 'Проверьте введённые данные.';

  @override
  String get languageAz => 'Azərbaycan dili';

  @override
  String get languageEn => 'English';

  @override
  String get languageRu => 'Русский';

  @override
  String get phoneHint => '50 123 45 67';
}
