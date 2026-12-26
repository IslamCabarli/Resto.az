// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get title => 'Resto • Кухня';

  @override
  String get signIn => 'Вход для персонала';

  @override
  String get phone => 'Номер телефона';

  @override
  String get send => 'Отправить код';

  @override
  String get code => 'Код из 6 цифр';

  @override
  String get verify => 'Войти';

  @override
  String get change => 'Сменить номер';

  @override
  String get resend => 'Отправить ещё раз';

  @override
  String wait(int seconds) {
    return 'Повторить через $seconds с';
  }

  @override
  String get signOut => 'Выйти';

  @override
  String get retry => 'Повторить';

  @override
  String get denied => 'У вас нет доступа к заказам этого ресторана.';

  @override
  String get sessionError => 'Сессия истекла. Войдите снова.';

  @override
  String get failure => 'Не удалось выполнить запрос.';

  @override
  String get validation => 'Проверьте номер или код.';

  @override
  String get limited => 'Подождите перед повторной попыткой.';

  @override
  String get fresh => 'Новые';

  @override
  String get preparing => 'Готовятся';

  @override
  String get ready => 'Готовы';

  @override
  String get accept => 'Принять';

  @override
  String get start => 'Начать готовить';

  @override
  String get finish => 'Готово';

  @override
  String get serve => 'Выдать';

  @override
  String table(int number) {
    return 'Стол $number';
  }

  @override
  String ticket(int id) {
    return 'Заказ №$id';
  }

  @override
  String venue(int id) {
    return 'Ресторан №$id';
  }

  @override
  String get empty => 'Нет заказов';

  @override
  String newTicket(int number) {
    return 'Новый заказ • Стол $number';
  }

  @override
  String get live => 'Онлайн';

  @override
  String get polling => 'Нет связи в реальном времени · каждые 5 с';

  @override
  String get stale => 'Сбой обновления. Показаны последние данные.';

  @override
  String get updateError => 'Статус не подтверждён. Проверьте заказ.';

  @override
  String get refresh => 'Обновить';

  @override
  String get language => 'Язык';

  @override
  String get dismiss => 'Закрыть';

  @override
  String get wakeFailed => 'Не удалось отключить спящий режим.';
}
