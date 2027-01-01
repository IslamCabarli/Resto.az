// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'Resto';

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
  String get scanTable => 'Сканировать QR-код';

  @override
  String get scanGuide => 'Наведите камеру на QR-код на столике.';

  @override
  String get scanDenied =>
      'Нет доступа к камере. Разрешите доступ в настройках приложения и повторите попытку.';

  @override
  String get scanCameraError => 'Камера недоступна. Попробуйте ещё раз.';

  @override
  String get scanInvalid =>
      'Столик не найден. Снова отсканируйте QR-код Resto на столике.';

  @override
  String get scanChecking => 'Проверяем столик…';

  @override
  String get scanManual => 'Ввести тестовый код';

  @override
  String get scanSubmit => 'Проверить столик';

  @override
  String get scanAgain => 'Вернуться к камере';

  @override
  String get cart => 'Корзина';

  @override
  String get menuEmpty => 'В меню пока нет блюд.';

  @override
  String get categoryEmpty => 'В этом разделе пока нет блюд.';

  @override
  String get dishUnavailable => 'Сейчас недоступно';

  @override
  String get cartEmpty => 'Корзина пуста.';

  @override
  String get dishNote => 'Пожелание к блюду';

  @override
  String get dishNoteHint => 'Например: без лука';

  @override
  String get cartSubtotal => 'Подытог';

  @override
  String get cartDiscount => 'Скидка';

  @override
  String get cartEstimate => 'Примерная сумма';

  @override
  String get previewNotice =>
      'Итоговая сумма рассчитывается при оформлении заказа.';

  @override
  String get changeCart => 'Очистить корзину?';

  @override
  String get changeCartBody =>
      'Корзина относится к другому ресторану или столику. При продолжении блюда и заметки будут удалены.';

  @override
  String get keepCart => 'Оставить корзину';

  @override
  String get replaceCart => 'Очистить и продолжить';

  @override
  String get unboundCart => 'Столик не выбран';

  @override
  String tableNumber(int number) {
    return 'Столик $number';
  }

  @override
  String cartCount(int count) {
    return 'Корзина ($count)';
  }

  @override
  String increaseDish(String dish) {
    return 'Добавить: $dish';
  }

  @override
  String decreaseDish(String dish) {
    return 'Убрать: $dish';
  }

  @override
  String restaurantNumber(int id) {
    return 'Ресторан №$id';
  }

  @override
  String get payment => 'Оплата';

  @override
  String get orderStatus => 'Статус заказа';

  @override
  String get walletUnavailable =>
      'Оплата через мобильный кошелёк пока недоступна.';

  @override
  String get simulationInfo => 'Тестовый режим. Деньги не спишутся.';

  @override
  String get simulatePayment => 'Имитировать оплату';

  @override
  String get paymentSending => 'Отправка запроса…';

  @override
  String get paymentPending => 'Ждём подтверждения оплаты.';

  @override
  String get loyaltyError => 'Не удалось загрузить прогресс до купона.';

  @override
  String get profileName => 'Ваше имя';

  @override
  String get profileEdit => 'Изменить имя';

  @override
  String get profileSave => 'Сохранить';

  @override
  String get profileVisibility => 'Ваше имя будет видно в ваших отзывах.';

  @override
  String get orderHistory => 'Мои заказы';

  @override
  String get historyEmpty => 'У вас пока нет заказов.';

  @override
  String get pagePrevious => 'Предыдущая страница';

  @override
  String get pageNext => 'Следующая страница';

  @override
  String pageNumber(int page) {
    return 'Страница $page';
  }

  @override
  String get loyaltyTitle => 'Прогресс до купона';

  @override
  String get loyaltyMinimum => 'Минимальная сумма заказа';

  @override
  String get reviewWrite => 'Написать отзыв';

  @override
  String get reviewPrompt => 'Оцените ресторан';

  @override
  String get reviewOptional => 'Комментарий (необязательно)';

  @override
  String get reviewPublic => 'Ваш отзыв и имя будут видны всем.';

  @override
  String get reviewSend => 'Опубликовать отзыв';

  @override
  String get reviewPosted => 'Отзыв опубликован.';

  @override
  String get reviewDenied =>
      'Нельзя оставить отзыв по этому заказу. Возможно, отзыв уже отправлен.';

  @override
  String reviewStars(int stars) {
    return '$stars из 5';
  }

  @override
  String get reviewView => 'Открыть ресторан';

  @override
  String get checkout => 'Проверить заказ';

  @override
  String get placeOrder => 'Оформить заказ';

  @override
  String get checkoutSignIn => 'Войдите, чтобы оформить заказ.';

  @override
  String get couponLabel => 'Купон';

  @override
  String get couponEmpty => 'Нет активных купонов.';

  @override
  String get couponNone => 'Без купона';

  @override
  String couponNumber(int id) {
    return 'Купон №$id';
  }

  @override
  String get orderTotal => 'Итого';

  @override
  String orderNumber(int id) {
    return 'Заказ №$id';
  }

  @override
  String get orderCreated => 'Заказ создан';

  @override
  String get orderPaid => 'Оплачено';

  @override
  String get orderAccepted => 'Принят';

  @override
  String get orderPreparing => 'Готовится';

  @override
  String get orderReady => 'Готов';

  @override
  String get orderServed => 'Подан';

  @override
  String get orderCancelled => 'Отменён';

  @override
  String get cancelOrder => 'Отменить заказ';

  @override
  String get cancelOrderConfirm =>
      'Отменить заказ? Использованный купон не вернётся.';

  @override
  String get keepOrder => 'Оставить заказ';

  @override
  String get cancelOrderBlocked =>
      'Отмена невозможна из-за статуса заказа или оплаты.';

  @override
  String get cancelOrderUnknown =>
      'Отмена не подтверждена. Обновите статус заказа.';

  @override
  String get cancelNotRefund =>
      'Отмена не означает возврат денег. Если вы оплатили заказ, свяжитесь с рестораном.';

  @override
  String get retryCheckout => 'Повторить отправку заказа';

  @override
  String get retryCheckoutHint =>
      'Подтверждение не получено. Повторите отправку или проверьте свои заказы. Изменение корзины создаст новый заказ.';

  @override
  String get orderRefunded => 'Деньги возвращены';

  @override
  String get orderUnavailable => 'Заказ не найден.';

  @override
  String get orderUncertain =>
      'Не удалось подтвердить создание заказа. Уточните в ресторане, прежде чем заказывать снова.';

  @override
  String get cartItemGone =>
      'Один из товаров больше недоступен. Обновите меню. Корзина сохранена.';

  @override
  String get orderRejected => 'Проверьте блюда, столик и купон.';

  @override
  String get orderRefreshError =>
      'Не удалось обновить статус. Показаны последние данные.';

  @override
  String get cartBack => 'Вернуться в корзину';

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
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get termsOfUse => 'Условия использования';

  @override
  String get phoneTitle => 'Ваш номер телефона';

  @override
  String get phoneBody => 'Мы отправим вам код подтверждения по SMS.';

  @override
  String get phoneLabel => 'Номер телефона';

  @override
  String get phoneInvalid => 'Введите 9-значный номер Азербайджана.';

  @override
  String get sendCode => 'Отправить код';

  @override
  String get continueGuest => 'Продолжить как гость';

  @override
  String get pleaseWait => 'Подождите…';

  @override
  String get otpTitle => 'Введите код из SMS';

  @override
  String codeSentTo(String phone) {
    return 'Код отправлен на $phone.';
  }

  @override
  String get codeLabel => '6-значный код';

  @override
  String get codeInvalid => 'Введите 6-значный код.';

  @override
  String resendIn(int seconds) {
    return 'Повторить через $seconds с';
  }

  @override
  String get resendCode => 'Отправить код повторно';

  @override
  String get changePhone => 'Изменить номер';

  @override
  String get retry => 'Повторить';

  @override
  String get deleteAccount => 'Удалить аккаунт';

  @override
  String get deleteAccountTitle => 'Удалить аккаунт?';

  @override
  String get deleteAccountInfo =>
      'Отменить это действие нельзя. Номер телефона, имя, тексты отзывов и примечания к заказам будут удалены. Все сеансы завершатся. Оценки и финансовые записи сохранятся. В новом аккаунте не будет прежней истории и купонов.';

  @override
  String get keepAccount => 'Оставить аккаунт';

  @override
  String get accountDeleted => 'Аккаунт удалён.';

  @override
  String get deleteAccountPending =>
      'Дождитесь завершения платежа или обслуживания.';

  @override
  String get logout => 'Выйти';

  @override
  String get guestName => 'Гость';

  @override
  String get backHome => 'Главная';

  @override
  String get languageAz => 'Azərbaycan dili';

  @override
  String get languageEn => 'English';

  @override
  String get languageRu => 'Русский';

  @override
  String get phoneHint => '50 123 45 67';

  @override
  String get restaurantPhoto => 'Фото ресторана';

  @override
  String restaurantRating(String rating) {
    return '★ $rating';
  }

  @override
  String reviewCount(int count) {
    return '$count отзывов';
  }

  @override
  String distanceMeters(int meters) {
    return '$meters м';
  }

  @override
  String get priceUnavailable => 'Бюджет не указан';

  @override
  String perPerson(String price) {
    return 'На человека ~$price';
  }

  @override
  String get hasDiscount => 'Есть скидки';

  @override
  String get filters => 'Фильтры';

  @override
  String get close => 'Закрыть';

  @override
  String get budgetPerPerson => 'Бюджет на человека (AZN)';

  @override
  String get budgetMin => 'Минимум';

  @override
  String get budgetMax => 'Максимум';

  @override
  String get budgetInvalid => 'Введите сумму, например 20,50.';

  @override
  String get budgetRangeInvalid => 'Минимум не может быть больше максимума.';

  @override
  String get cuisine => 'Кухня';

  @override
  String get allCuisines => 'Все';

  @override
  String get cuisineAzerbaijani => 'Азербайджанская';

  @override
  String get cuisineDemoAzerbaijani => 'Азербайджанская (демо)';

  @override
  String get cuisineGrill => 'Гриль';

  @override
  String get discountsOnly => 'Только со скидками';

  @override
  String get sortBy => 'Сортировка';

  @override
  String get sortRating => 'По рейтингу';

  @override
  String get sortPriceAsc => 'Сначала дешевле';

  @override
  String get sortPriceDesc => 'Сначала дороже';

  @override
  String get sortDistance => 'По расстоянию';

  @override
  String get applyFilters => 'Применить';

  @override
  String get resetFilters => 'Сбросить фильтры';

  @override
  String get searchRestaurants => 'Найти ресторан или блюдо';

  @override
  String get clearSearch => 'Очистить поиск';

  @override
  String get nearMe => 'Рядом со мной';

  @override
  String get locationEnabled => 'Геопозиция вкл. · отключить';

  @override
  String get filtersActive => 'Фильтры включены';

  @override
  String get locationDisabled =>
      'Геолокация выключена. Её можно включить в настройках устройства.';

  @override
  String get locationDenied =>
      'Нет доступа к геопозиции. Просмотр ресторанов остаётся доступным.';

  @override
  String get locationDeniedForever =>
      'При желании разрешите геолокацию в настройках приложения. Просмотр доступен.';

  @override
  String get locationUnavailable =>
      'Не удалось определить местоположение. Повторите попытку или продолжите без него.';

  @override
  String get locationOptional =>
      'Геопозиция необязательна и нужна только для поиска ресторанов рядом.';

  @override
  String get loadingRestaurants => 'Загрузка ресторанов';

  @override
  String get noRestaurants =>
      'Подходящих ресторанов нет. Измените поиск или фильтры.';

  @override
  String get resetSearch => 'Сбросить поиск';

  @override
  String restaurantsFound(int count) {
    return '$count ресторанов';
  }

  @override
  String get loadMore => 'Показать ещё';

  @override
  String get endOfResults => 'Все результаты показаны';

  @override
  String get loadingRestaurant => 'Загрузка ресторана';

  @override
  String get restaurantNotFound => 'Ресторан не найден.';

  @override
  String get address => 'Адрес';

  @override
  String get addressUnavailable => 'Адрес не указан.';

  @override
  String get phoneUnavailable => 'Телефон не указан.';

  @override
  String get callRestaurant => 'Позвонить';

  @override
  String get directions => 'Как добраться';

  @override
  String get googleMaps => 'Google Maps';

  @override
  String get waze => 'Waze';

  @override
  String get coordinatesUnavailable => 'Координаты для маршрута не указаны.';

  @override
  String get viewMenu => 'Посмотреть меню';

  @override
  String get recentReviews => 'Последние отзывы';

  @override
  String get loadingReviews => 'Загрузка отзывов';

  @override
  String get retryReviews => 'Повторить загрузку отзывов';

  @override
  String get noReviews => 'Пока нет отзывов.';

  @override
  String get linkUnavailable =>
      'Не удалось открыть ссылку. Проверьте, установлено ли подходящее приложение или браузер.';
}
