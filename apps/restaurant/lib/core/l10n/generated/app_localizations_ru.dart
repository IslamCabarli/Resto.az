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
  String get retryCheckout => 'Отправить снова';

  @override
  String get retryCheckoutHint =>
      'Подтверждение не получено. Повторите отправку или проверьте свои заказы. Изменение корзины создаст новый заказ.';

  @override
  String get retryReviews => 'Обновить отзывы';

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
  String get menu => 'Меню';

  @override
  String get ordersTab => 'Заказы';

  @override
  String get inStock => 'В наличии';

  @override
  String get soldOut => 'Закончилось';

  @override
  String get newItem => 'Добавить блюдо';

  @override
  String get editItem => 'Изменить';

  @override
  String get archiveItem => 'В архив';

  @override
  String get archivedItem => 'В архиве';

  @override
  String get archivePrompt =>
      'Переместить блюдо в архив? Оно исчезнет из меню для гостей. Старые заказы не изменятся.';

  @override
  String get menuCancel => 'Отмена';

  @override
  String get saveItem => 'Сохранить';

  @override
  String get dishName => 'Название';

  @override
  String get dishDescription => 'Описание';

  @override
  String get dishPrice => 'Цена (₼)';

  @override
  String get salePercent => 'Скидка (%)';

  @override
  String get saleHint =>
      '1–90. Оставьте поле пустым, чтобы снять активную скидку.';

  @override
  String get requiredAz => 'Нужно название на азербайджанском.';

  @override
  String get menuInvalid =>
      'Проверьте название, цену и скидку. Для каждого описания нужно название на том же языке.';

  @override
  String get menuChanged => 'Блюдо изменилось. Обновите меню и проверьте цену.';

  @override
  String get menuForbidden => 'Нет прав для этого действия. Обновите меню.';

  @override
  String get menuOffline => 'Нет соединения. Проверьте сеть и обновите меню.';

  @override
  String get menuUnsure =>
      'Изменение не подтверждено. Обновите меню перед новой попыткой.';

  @override
  String get menuEmpty => 'В меню нет категорий.';

  @override
  String get menuSaved => 'Изменения сохранены.';

  @override
  String get wakeFailed => 'Не удалось отключить спящий режим.';
}
