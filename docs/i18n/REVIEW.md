# Resto · AZ / EN / RU mətn yoxlaması

Mənbə: hər iki tətbiqin `lib/core/l10n/arb/app_{az,en,ru}.arb` faylları. Yenilə: `python tools/review_i18n.py` · Yoxla: `python tools/review_i18n.py --check` (Python 3.10+).

İslam üçün: qeyddə tətbiqi, açarı, dili və təklif olunan mətni göstərin. Bu sənəd avtomatik yaranır; dəyişikliklər rəy alındıqdan sonra ARB-də edilməlidir.

- **Çatışmır**: açar yoxdur, mətn boşdur və ya sətir deyil. `@` metadatası sayılmır.
- **EN ilə eyni**: AZ/RU mətni kənar boşluqlar və hərf registri nəzərə alınmadan ingiliscə ilə eynidir. Brend, dil adı və ölçü vahidi kimi uyğunluqlar səhv olmaya bilər.
- **Düymə / Uzun**: yığcam idarəetmə mətnində 22, digər mətnlərdə 72 simvoldan çox. Dil və simvol sayı göstərilir. Dəyişənlər olduğu kimi sayılır; bu, daşma sübutu deyil. 320 px və 200% mətn ölçüsündə yoxlayın. Saylar dil deyil, unikal açar sayıdır.

## Müştəri · `customer`

**194 açar** · çatışmır: 0 · EN ilə eyni: 10 · uzunluq: 11

| Açar | AZ | EN | RU | Yoxlama |
|---|---|---|---|---|
| `accountDeleted` | Hesab silindi. | Account deleted. | Аккаунт удалён. | — |
| `address` | Ünvan | Address | Адрес | — |
| `addressUnavailable` | Ünvan göstərilməyib. | No address provided. | Адрес не указан. | — |
| `allCuisines` | Hamısı | All | Все | — |
| `appName` | Resto | Resto | Resto | EN ilə eyni: AZ, RU |
| `applyFilters` | Tətbiq et | Apply filters | Применить | — |
| `backHome` | Ana səhifə | Home | Главная | — |
| `budgetInvalid` | Düzgün məbləğ yazın (məsələn, 20,50). | Enter an amount, e.g. 20.50. | Введите сумму, например 20,50. | — |
| `budgetMax` | Maksimum | Maximum | Максимум | — |
| `budgetMin` | Minimum | Minimum | Минимум | EN ilə eyni: AZ |
| `budgetPerPerson` | Adambaşı büdcə (AZN) | Budget per person (AZN) | Бюджет на человека (AZN) | — |
| `budgetRangeInvalid` | Minimum maksimumdan böyük ola bilməz. | Minimum cannot exceed maximum. | Минимум не может быть больше максимума. | — |
| `callRestaurant` | Zəng et | Call restaurant | Позвонить | — |
| `cancelNotRefund` | Ləğv pulun qaytarıldığını bildirmir. Ödəniş etmisinizsə, restoranla əlaqə saxlayın. | Cancellation does not confirm a refund. If you paid, contact the restaurant. | Отмена не означает возврат денег. Если вы оплатили заказ, свяжитесь с рестораном. | Uzun: AZ 83, EN 76, RU 81 |
| `cancelOrder` | Sifarişi ləğv et | Cancel order | Отменить заказ | — |
| `cancelOrderBlocked` | Ödəniş və ya sifariş statusuna görə ləğv mümkün olmadı. | The payment or order status prevented cancellation. | Отмена невозможна из-за статуса заказа или оплаты. | — |
| `cancelOrderConfirm` | Sifariş ləğv edilsin? İstifadə edilmiş kupon qaytarılmayacaq. | Cancel this order? Any coupon used will not be restored. | Отменить заказ? Использованный купон не вернётся. | — |
| `cancelOrderUnknown` | Ləğv təsdiqlənmədi. Sifarişin vəziyyətini yeniləyin. | Cancellation is unconfirmed. Refresh the order status. | Отмена не подтверждена. Обновите статус заказа. | — |
| `cart` | Səbət | Cart | Корзина | — |
| `cartBack` | Səbətə qayıt | Back to cart | Вернуться в корзину | — |
| `cartCount` | Səbət ({count}) | Cart ({count}) | Корзина ({count}) | — |
| `cartDiscount` | Endirim | Discount | Скидка | — |
| `cartEmpty` | Səbətiniz boşdur. | Your cart is empty. | Корзина пуста. | — |
| `cartEstimate` | Təxmini yekun | Estimated total | Примерная сумма | — |
| `cartItemGone` | Səbətdəki məhsullardan biri artıq yoxdur. Menyunu yeniləyin. Səbətiniz saxlanıldı. | An item is no longer available. Refresh the menu. Your cart is saved. | Один из товаров больше недоступен. Обновите меню. Корзина сохранена. | Uzun: AZ 82 |
| `cartSubtotal` | Ara cəm | Subtotal | Подытог | — |
| `categoryEmpty` | Bu bölmədə hələ yemək yoxdur. | No dishes in this category yet. | В этом разделе пока нет блюд. | — |
| `changeCart` | Səbət təmizlənsin? | Clear your cart? | Очистить корзину? | — |
| `changeCartBody` | Səbət başqa restorana və ya masaya aiddir. Davam etsəniz, əvvəlki yeməklər və qeydlər silinəcək. | This cart is for another restaurant or table. Continuing will remove its dishes and notes. | Корзина относится к другому ресторану или столику. При продолжении блюда и заметки будут удалены. | Uzun: AZ 96, EN 90, RU 97 |
| `changePhone` | Nömrəni dəyiş | Change number | Изменить номер | — |
| `checkout` | Sifarişi yoxla | Review order | Проверить заказ | — |
| `checkoutSignIn` | Sifariş vermək üçün daxil olun. | Sign in to place your order. | Войдите, чтобы оформить заказ. | — |
| `clearSearch` | Axtarışı təmizlə | Clear search | Очистить поиск | — |
| `close` | Bağla | Close | Закрыть | — |
| `codeInvalid` | 6 rəqəmli kod daxil edin. | Enter a 6-digit code. | Введите 6-значный код. | — |
| `codeLabel` | 6 rəqəmli kod | 6-digit code | 6-значный код | — |
| `codeSentTo` | Kod {phone} nömrəsinə göndərildi. | Code sent to {phone}. | Код отправлен на {phone}. | — |
| `comingSoon` | Bu bölmə növbəti mərhələdə hazırlanacaq. | This section will be built in the next phase. | Этот раздел появится на следующем этапе. | — |
| `continueGuest` | Qonaq kimi davam et | Continue as guest | Продолжить как гость | — |
| `coordinatesUnavailable` | Xəritə üçün koordinatlar yoxdur. | Coordinates unavailable for directions. | Координаты для маршрута не указаны. | — |
| `couponEmpty` | Aktiv kupon yoxdur. | No active coupons. | Нет активных купонов. | — |
| `couponLabel` | Kupon | Coupon | Купон | — |
| `couponNone` | Kuponsuz | No coupon | Без купона | — |
| `couponNumber` | Kupon №{id} | Coupon #{id} | Купон №{id} | — |
| `cuisine` | Mətbəx | Cuisine | Кухня | — |
| `cuisineAzerbaijani` | Azərbaycan | Azerbaijani | Азербайджанская | — |
| `cuisineDemoAzerbaijani` | Azərbaycan (demo) | Azerbaijani (demo) | Азербайджанская (демо) | — |
| `cuisineGrill` | Qril | Grill | Гриль | — |
| `decreaseDish` | Birini çıxar: {dish} | Remove one: {dish} | Убрать: {dish} | — |
| `deleteAccount` | Hesabı sil | Delete account | Удалить аккаунт | — |
| `deleteAccountInfo` | Bu əməliyyatı geri qaytarmaq olmur. Telefon nömrəniz, adınız, rəy mətnləri və sifariş qeydləriniz silinəcək. Bütün cihazlarda sessiyalar bağlanacaq. Bal və maliyyə qeydləri saxlanılacaq. Yenidən girişdə əvvəlki tarixçə və kuponlar əlçatan olmayacaq. | This cannot be undone. Your phone number, name, review text and order notes will be removed. All sessions will be revoked. Ratings and financial records are retained. A new account will not have your history or coupons. | Отменить это действие нельзя. Номер телефона, имя, тексты отзывов и примечания к заказам будут удалены. Все сеансы завершатся. Оценки и финансовые записи сохранятся. В новом аккаунте не будет прежней истории и купонов. | Uzun: AZ 249, EN 219, RU 218 |
| `deleteAccountPending` | Ödənişin və ya xidmətin tamamlanmasını gözləyin. | Wait for pending payments or service to finish. | Дождитесь завершения платежа или обслуживания. | — |
| `deleteAccountTitle` | Hesab silinsin? | Delete your account? | Удалить аккаунт? | — |
| `directions` | Yol tap | Get directions | Как добраться | — |
| `discountsOnly` | Yalnız endirimli | Offers only | Только со скидками | — |
| `dishNote` | Yemək üçün qeyd | Note for the kitchen | Пожелание к блюду | — |
| `dishNoteHint` | Məsələn: soğansız | For example: no onions | Например: без лука | — |
| `dishUnavailable` | Hazırda yoxdur | Currently unavailable | Сейчас недоступно | — |
| `distanceMeters` | {meters} m | {meters} m | {meters} м | EN ilə eyni: AZ |
| `endOfResults` | Bütün nəticələr göstərildi | All results shown | Все результаты показаны | — |
| `errorGeneric` | Nəsə alınmadı. Yenidən cəhd edin. | Something went wrong. Please try again. | Что-то пошло не так. Попробуйте ещё раз. | — |
| `errorNetwork` | İnternet bağlantısını yoxlayıb yenidən cəhd edin. | Check your internet connection and try again. | Проверьте подключение к интернету и повторите попытку. | — |
| `errorRateLimit` | Çox cəhd etdiniz. Bir az sonra yenidən yoxlayın. | Too many attempts. Please try again later. | Слишком много попыток. Попробуйте позже. | — |
| `errorSession` | Sessiya bitib. Yenidən daxil olun. | Your session expired. Please sign in again. | Сессия истекла. Войдите снова. | — |
| `errorStorage` | Cihazda məlumat saxlanılmadı. Yenidən cəhd edin. | Could not save data on this device. Please try again. | Не удалось сохранить данные на устройстве. Попробуйте ещё раз. | — |
| `errorValidation` | Daxil etdiyiniz məlumatı yoxlayın. | Check the information you entered. | Проверьте введённые данные. | — |
| `filters` | Filtrlər | Filters | Фильтры | — |
| `filtersActive` | Filtrlər aktivdir | Filters active | Фильтры включены | — |
| `googleMaps` | Google Maps | Google Maps | Google Maps | EN ilə eyni: AZ, RU |
| `guestName` | Qonaq | Guest | Гость | — |
| `guestNotice` | Restoranlara baxmaq üçün giriş lazım deyil. | Browse restaurants without signing in. | Просматривайте рестораны без входа. | — |
| `hasDiscount` | Endirim var | Offers available | Есть скидки | — |
| `historyEmpty` | Hələ sifarişiniz yoxdur. | You haven’t placed an order yet. | У вас пока нет заказов. | — |
| `increaseDish` | Əlavə et: {dish} | Add one: {dish} | Добавить: {dish} | — |
| `keepAccount` | Hesabı saxla | Keep account | Оставить аккаунт | — |
| `keepCart` | Səbəti saxla | Keep cart | Оставить корзину | — |
| `keepOrder` | Sifarişi saxla | Keep order | Оставить заказ | — |
| `language` | Dil | Language | Язык | — |
| `languageAz` | Azərbaycan dili | Azərbaycan dili | Azərbaycan dili | EN ilə eyni: AZ, RU |
| `languageEn` | English | English | English | EN ilə eyni: AZ, RU |
| `languageRu` | Русский | Русский | Русский | EN ilə eyni: AZ, RU |
| `linkUnavailable` | Keçid açılmadı. Uyğun tətbiq və ya brauzer quraşdırıldığını yoxlayın. | Unable to open the link. Check that a compatible app or browser is installed. | Не удалось открыть ссылку. Проверьте, установлено ли подходящее приложение или браузер. | Uzun: EN 77, RU 87 |
| `loadMore` | Daha çox göstər | Load more | Показать ещё | — |
| `loadingRestaurant` | Restoran yüklənir | Loading restaurant | Загрузка ресторана | — |
| `loadingRestaurants` | Restoranlar yüklənir | Loading restaurants | Загрузка ресторанов | — |
| `loadingReviews` | Rəylər yüklənir | Loading reviews | Загрузка отзывов | — |
| `locationDenied` | Məkan icazəsi verilmədi. Restoranlara yenə baxa bilərsiniz. | Location permission was denied. You can still browse restaurants. | Нет доступа к геопозиции. Просмотр ресторанов остаётся доступным. | — |
| `locationDeniedForever` | Məkan icazəsini cihazın tətbiq ayarlarından aça bilərsiniz. Baxış açıqdır. | Enable location in the app’s device settings if you wish. Browsing is still available. | При желании разрешите геолокацию в настройках приложения. Просмотр доступен. | Uzun: AZ 74, EN 86, RU 76 |
| `locationDisabled` | Məkan xidməti sönülüdür. İstəsəniz cihaz ayarlarından aktiv edin. | Location services are off. You can enable them in device settings. | Геолокация выключена. Её можно включить в настройках устройства. | — |
| `locationEnabled` | Məkan aktivdir · söndür | Location on · turn off | Геопозиция вкл. · отключить | — |
| `locationOptional` | Məkan paylaşımı istəyə bağlıdır; yalnız yaxınlıqdakı restoranları tapmaq üçündür. | Location sharing is optional and only used to find nearby restaurants. | Геопозиция необязательна и нужна только для поиска ресторанов рядом. | Uzun: AZ 81 |
| `locationUnavailable` | Məkan tapılmadı. Yenidən cəhd edin və ya məkansız davam edin. | Location unavailable. Try again or continue without it. | Не удалось определить местоположение. Повторите попытку или продолжите без него. | Uzun: RU 80 |
| `logout` | Çıxış | Sign out | Выйти | — |
| `loyaltyError` | Kupon sayğacını yükləmək mümkün olmadı. | Could not load coupon progress. | Не удалось загрузить прогресс до купона. | — |
| `loyaltyMinimum` | Minimum sifariş məbləği | Minimum order amount | Минимальная сумма заказа | — |
| `loyaltyTitle` | Kupona doğru | Coupon progress | Прогресс до купона | — |
| `menu` | Menyu | Menu | Меню | — |
| `menuEmpty` | Menyuda hələ yemək yoxdur. | No dishes on the menu yet. | В меню пока нет блюд. | — |
| `nearMe` | Yaxınımda | Near me | Рядом со мной | — |
| `noRestaurants` | Uyğun restoran tapılmadı. Axtarışı və filtrləri dəyişin. | No matching restaurants. Try changing your search or filters. | Подходящих ресторанов нет. Измените поиск или фильтры. | — |
| `noReviews` | Hələ rəy yoxdur. | No reviews yet. | Пока нет отзывов. | — |
| `orderAccepted` | Qəbul edildi | Accepted | Принят | — |
| `orderCancelled` | Ləğv edildi | Cancelled | Отменён | — |
| `orderCreated` | Sifariş yaradıldı | Order created | Заказ создан | — |
| `orderHistory` | Sifarişlərim | My orders | Мои заказы | — |
| `orderNumber` | Sifariş №{id} | Order #{id} | Заказ №{id} | — |
| `orderPaid` | Ödənildi | Paid | Оплачено | — |
| `orderPreparing` | Hazırlanır | Preparing | Готовится | — |
| `orderReady` | Hazırdır | Ready | Готов | — |
| `orderRefreshError` | Status yenilənmədi. Son məlumat göstərilir. | Status could not be refreshed. Showing the last update. | Не удалось обновить статус. Показаны последние данные. | — |
| `orderRefunded` | Ödəniş geri qaytarıldı | Refunded | Деньги возвращены | — |
| `orderRejected` | Yeməkləri, masanı və kuponu yenidən yoxlayın. | Check the dishes, table and coupon again. | Проверьте блюда, столик и купон. | — |
| `orderServed` | Təqdim edildi | Served | Подан | — |
| `orderStatus` | Sifarişin vəziyyəti | Order status | Статус заказа | — |
| `orderTotal` | Yekun | Total | Итого | — |
| `orderUnavailable` | Sifariş tapılmadı. | Order not found. | Заказ не найден. | — |
| `orderUncertain` | Sifarişin yaradıldığını təsdiqləyə bilmədik. Təkrar sifariş verməzdən əvvəl restoranla dəqiqləşdirin. | We couldn’t confirm whether the order was placed. Check with the restaurant before ordering again. | Не удалось подтвердить создание заказа. Уточните в ресторане, прежде чем заказывать снова. | Uzun: AZ 101, EN 98, RU 90 |
| `otpTitle` | SMS kodunu daxil edin | Enter the SMS code | Введите код из SMS | — |
| `pageNext` | Növbəti səhifə | Next page | Следующая страница | — |
| `pageNotFound` | Səhifə tapılmadı | Page not found | Страница не найдена | — |
| `pageNumber` | Səhifə {page} | Page {page} | Страница {page} | — |
| `pagePrevious` | Əvvəlki səhifə | Previous page | Предыдущая страница | — |
| `payment` | Ödəniş | Payment | Оплата | — |
| `paymentPending` | Ödənişin təsdiqini gözləyirik. | Waiting for payment confirmation. | Ждём подтверждения оплаты. | — |
| `paymentSending` | Sorğu göndərilir… | Sending request… | Отправка запроса… | — |
| `perPerson` | Adambaşı ~{price} | Per person ~{price} | На человека ~{price} | — |
| `phoneBody` | Giriş üçün sizə SMS təsdiq kodu göndərəcəyik. | We will send you a verification code by SMS. | Мы отправим вам код подтверждения по SMS. | — |
| `phoneHint` | 50 123 45 67 | 50 123 45 67 | 50 123 45 67 | EN ilə eyni: AZ, RU |
| `phoneInvalid` | 9 rəqəmli Azərbaycan nömrəsi daxil edin. | Enter a 9-digit Azerbaijan phone number. | Введите 9-значный номер Азербайджана. | — |
| `phoneLabel` | Telefon nömrəsi | Phone number | Номер телефона | — |
| `phoneTitle` | Telefon nömrəniz | Your phone number | Ваш номер телефона | — |
| `phoneUnavailable` | Telefon göstərilməyib. | No phone number provided. | Телефон не указан. | — |
| `placeOrder` | Sifarişi təsdiqlə | Place order | Оформить заказ | — |
| `pleaseWait` | Gözləyin… | Please wait… | Подождите… | — |
| `previewNotice` | Yekun qiymət sifariş yaradılarkən hesablanır. | The final price is calculated when you place the order. | Итоговая сумма рассчитывается при оформлении заказа. | — |
| `priceUnavailable` | Büdcə məlumatı yoxdur | Budget unavailable | Бюджет не указан | — |
| `profile` | Profil | Profile | Профиль | — |
| `profileEdit` | Adı dəyiş | Edit name | Изменить имя | — |
| `profileName` | Adınız | Your name | Ваше имя | — |
| `profileSave` | Yadda saxla | Save | Сохранить | — |
| `profileVisibility` | Adınız yazdığınız rəylərdə görünəcək. | Your name will appear on your reviews. | Ваше имя будет видно в ваших отзывах. | — |
| `recentReviews` | Son rəylər | Recent reviews | Последние отзывы | — |
| `replaceCart` | Təmizlə və davam et | Clear and continue | Очистить и продолжить | — |
| `resendCode` | Kodu yenidən göndər | Resend code | Отправить код повторно | — |
| `resendIn` | Yenidən göndər: {seconds} san. | Resend in {seconds}s | Повторить через {seconds} с | — |
| `resetFilters` | Filtrləri sıfırla | Reset filters | Сбросить фильтры | — |
| `resetSearch` | Axtarışı sıfırla | Reset search | Сбросить поиск | — |
| `restaurant` | Restoran | Restaurant | Ресторан | — |
| `restaurantNotFound` | Restoran tapılmadı. | Restaurant not found. | Ресторан не найден. | — |
| `restaurantNumber` | Restoran №{id} | Restaurant #{id} | Ресторан №{id} | — |
| `restaurantPhoto` | Restoran şəkli | Restaurant photo | Фото ресторана | — |
| `restaurantRating` | ★ {rating} | ★ {rating} | ★ {rating} | EN ilə eyni: AZ, RU |
| `restaurantsFound` | {count} restoran | {count} restaurants | {count} ресторанов | — |
| `retry` | Yenidən cəhd et | Try again | Повторить | — |
| `retryCheckout` | Yenidən göndər | Retry the same order | Отправить снова | — |
| `retryCheckoutHint` | Təsdiq alınmadı. Eyni sifarişi yenidən göndərə və ya sifarişlərinizə baxa bilərsiniz. Səbəti dəyişsəniz, bu, yeni sifariş sayılacaq. | No confirmation received. Retry the same order or check your orders. Changing the cart starts a new order. | Подтверждение не получено. Повторите отправку или проверьте свои заказы. Изменение корзины создаст новый заказ. | Uzun: AZ 132, EN 106, RU 111 |
| `retryReviews` | Rəyləri yenilə | Retry reviews | Обновить отзывы | — |
| `reviewCount` | {count} rəy | {count} reviews | {count} отзывов | — |
| `reviewDenied` | Bu sifariş üçün rəy qəbul edilmədi. Artıq rəy yazmış ola bilərsiniz. | This order is not eligible or has already been reviewed. | Нельзя оставить отзыв по этому заказу. Возможно, отзыв уже отправлен. | — |
| `reviewOptional` | Şərh (istəyə görə) | Comment (optional) | Комментарий (необязательно) | — |
| `reviewPosted` | Rəyiniz paylaşıldı. | Review published. | Отзыв опубликован. | — |
| `reviewPrompt` | Restoranı qiymətləndirin | Rate the restaurant | Оцените ресторан | — |
| `reviewPublic` | Rəyiniz restoranda adınızla açıq paylaşılacaq. | Your review and display name will be public. | Ваш отзыв и имя будут видны всем. | — |
| `reviewSend` | Rəyi paylaş | Publish review | Опубликовать отзыв | — |
| `reviewStars` | 5 üzərindən {stars} bal | {stars} out of 5 | {stars} из 5 | — |
| `reviewView` | Restorana bax | View restaurant | Открыть ресторан | — |
| `reviewWrite` | Rəy yaz | Write a review | Написать отзыв | — |
| `scanAgain` | Kameraya qayıt | Back to camera | Вернуться к камере | — |
| `scanCameraError` | Kamera əlçatan deyil. Yenidən cəhd edin. | Camera unavailable. Please try again. | Камера недоступна. Попробуйте ещё раз. | — |
| `scanChecking` | Masa yoxlanılır… | Checking the table… | Проверяем столик… | — |
| `scanDenied` | Kameraya icazə verilməyib. Tətbiqin ayarlarında kamera icazəsini aktiv edib yenidən cəhd edin. | Camera permission is off. Allow camera access in app settings and try again. | Нет доступа к камере. Разрешите доступ в настройках приложения и повторите попытку. | Uzun: AZ 94, EN 76, RU 83 |
| `scanGuide` | Kameranı masadakı QR koda yönəldin. | Point the camera at the QR code on your table. | Наведите камеру на QR-код на столике. | — |
| `scanInvalid` | Masa tapılmadı. Masadakı Resto QR kodunu yenidən oxudun. | Table not found. Scan the Resto QR code on your table again. | Столик не найден. Снова отсканируйте QR-код Resto на столике. | — |
| `scanManual` | Test üçün kod daxil et | Enter test token | Ввести тестовый код | — |
| `scanSubmit` | Masanı yoxla | Check table | Проверить столик | — |
| `scanTable` | Masa QR kodunu oxut | Scan table QR | Сканировать QR-код | — |
| `searchRestaurants` | Restoran və ya yemək axtar | Search restaurants or dishes | Найти ресторан или блюдо | — |
| `sendCode` | Kod göndər | Send code | Отправить код | — |
| `signIn` | Daxil ol | Sign in | Войти | — |
| `simulatePayment` | Ödənişi sınaqdan keçir | Simulate payment | Имитировать оплату | — |
| `simulationInfo` | Sınaq rejimi. Hesabınızdan pul çıxılmayacaq. | Test mode. No money will be charged. | Тестовый режим. Деньги не спишутся. | — |
| `sortBy` | Sıralama | Sort by | Сортировка | — |
| `sortDistance` | Məsafəyə görə | Distance | По расстоянию | — |
| `sortPriceAsc` | Ucuzdan bahaya | Price: low to high | Сначала дешевле | — |
| `sortPriceDesc` | Bahadan ucuza | Price: high to low | Сначала дороже | — |
| `sortRating` | Reytinqə görə | Top rated | По рейтингу | — |
| `tableNumber` | Masa {number} | Table {number} | Столик {number} | — |
| `unboundCart` | Masa seçilməyib | No table selected | Столик не выбран | — |
| `verifyCode` | Kodu təsdiqlə | Verify code | Подтвердить код | — |
| `viewMenu` | Menyuya bax | View menu | Посмотреть меню | — |
| `walletUnavailable` | Hazırda mobil cüzdanla ödəniş mümkün deyil. | Mobile wallet payments are not available yet. | Оплата через мобильный кошелёк пока недоступна. | — |
| `waze` | Waze | Waze | Waze | EN ilə eyni: AZ, RU |
| `welcomeBody` | Restoran tap, masanın QR kodunu oxut və rahat sifariş et. | Find a restaurant, scan your table QR code and order with ease. | Найдите ресторан, сканируйте QR-код стола и заказывайте с удобством. | — |
| `welcomeTitle` | Bakının dadını kəşf et | Discover the taste of Baku | Откройте вкус Баку | — |

## Restoran · `restaurant`

**63 açar** · çatışmır: 0 · EN ilə eyni: 0 · uzunluq: 3

| Açar | AZ | EN | RU | Yoxlama |
|---|---|---|---|---|
| `accept` | Qəbul et | Accept | Принять | — |
| `archiveItem` | Arxivlə | Archive | В архив | — |
| `archivePrompt` | Məhsulu arxivə köçürək? Müştərilər onu görməyəcək. Köhnə sifarişlər dəyişməyəcək. | Archive this item? Customers will no longer see it. Existing orders will not change. | Переместить блюдо в архив? Оно исчезнет из меню для гостей. Старые заказы не изменятся. | Uzun: AZ 81, EN 84, RU 87 |
| `archivedItem` | Arxivdə | Archived | В архиве | — |
| `change` | Nömrəni dəyiş | Change number | Сменить номер | — |
| `code` | 6 rəqəmli kod | 6-digit code | Код из 6 цифр | — |
| `denied` | Bu restoranın sifarişlərinə girişiniz yoxdur. | You don’t have access to this restaurant’s orders. | У вас нет доступа к заказам этого ресторана. | — |
| `dishDescription` | Təsvir | Description | Описание | — |
| `dishName` | Ad | Name | Название | — |
| `dishPrice` | Qiymət (₼) | Price (₼) | Цена (₼) | — |
| `dismiss` | Bağla | Dismiss | Закрыть | — |
| `editItem` | Dəyiş | Edit | Изменить | — |
| `empty` | Sifariş yoxdur | No orders | Нет заказов | — |
| `failure` | Sorğunu tamamlamaq mümkün olmadı. | Could not complete the request. | Не удалось выполнить запрос. | — |
| `finish` | Hazırdır | Mark ready | Готово | — |
| `fresh` | Yeni | New | Новые | — |
| `inStock` | Var | Available | В наличии | — |
| `language` | Dil | Language | Язык | — |
| `limited` | Bir qədər gözləyib yenidən cəhd edin. | Please wait before trying again. | Подождите перед повторной попыткой. | — |
| `live` | Canlı | Live | Онлайн | — |
| `menu` | Menyu | Menu | Меню | — |
| `menuCancel` | Ləğv et | Cancel | Отмена | — |
| `menuChanged` | Məhsul dəyişib. Menyunu yeniləyin və yeni qiyməti yoxlayın. | This item has changed. Refresh the menu and check the latest price. | Блюдо изменилось. Обновите меню и проверьте цену. | — |
| `menuEmpty` | Menyu kateqoriyası yoxdur. | No menu categories yet. | В меню нет категорий. | — |
| `menuForbidden` | Bu əməliyyata icazəniz yoxdur. Menyunu yeniləyin. | You do not have permission. Refresh the menu. | Нет прав для этого действия. Обновите меню. | — |
| `menuInvalid` | Adı, qiyməti və endirimi yoxlayın. Təsvir üçün həmin dildə ad yazın. | Check the name, price and discount. Each description needs a name in the same language. | Проверьте название, цену и скидку. Для каждого описания нужно название на том же языке. | Uzun: EN 87, RU 87 |
| `menuOffline` | Menyuya qoşulmaq olmadı. Şəbəkəni yoxlayıb yeniləyin. | Cannot connect. Check your network and refresh the menu. | Нет соединения. Проверьте сеть и обновите меню. | — |
| `menuSaved` | Dəyişiklik yadda saxlanıldı. | Changes saved. | Изменения сохранены. | — |
| `menuUnsure` | Dəyişiklik təsdiqlənmədi. Yenidən cəhd etməzdən əvvəl menyunu yeniləyin. | Change not confirmed. Refresh the menu before trying again. | Изменение не подтверждено. Обновите меню перед новой попыткой. | — |
| `newItem` | Yeni məhsul | New item | Добавить блюдо | — |
| `newTicket` | Yeni sifariş • Masa {number} | New order • Table {number} | Новый заказ • Стол {number} | — |
| `ordersTab` | Sifarişlər | Orders | Заказы | — |
| `phone` | Mobil nömrə | Mobile number | Номер телефона | — |
| `polling` | Canlı bağlantı yoxdur · 5 san. yeniləmə | Live disconnected · 5s refresh | Нет связи в реальном времени · каждые 5 с | — |
| `preparing` | Hazırlanır | Preparing | Готовятся | — |
| `ready` | Hazır | Ready | Готовы | — |
| `refresh` | Yenilə | Refresh | Обновить | — |
| `requiredAz` | Azərbaycanca ad tələb olunur. | An Azerbaijani name is required. | Нужно название на азербайджанском. | — |
| `resend` | Yenidən göndər | Resend code | Отправить ещё раз | — |
| `retry` | Yenidən cəhd et | Try again | Повторить | — |
| `retryCheckout` | Yenidən göndər | Retry the same order | Отправить снова | — |
| `retryCheckoutHint` | Təsdiq alınmadı. Eyni sifarişi yenidən göndərə və ya sifarişlərinizə baxa bilərsiniz. Səbəti dəyişsəniz, bu, yeni sifariş sayılacaq. | No confirmation received. Retry the same order or check your orders. Changing the cart starts a new order. | Подтверждение не получено. Повторите отправку или проверьте свои заказы. Изменение корзины создаст новый заказ. | Uzun: AZ 132, EN 106, RU 111 |
| `retryReviews` | Rəyləri yenilə | Retry reviews | Обновить отзывы | — |
| `saleHint` | 1–90. Aktiv endirimi silmək üçün boş saxlayın. | 1–90. Leave empty to remove the active discount. | 1–90. Оставьте поле пустым, чтобы снять активную скидку. | — |
| `salePercent` | Endirim (%) | Discount (%) | Скидка (%) | — |
| `saveItem` | Yadda saxla | Save | Сохранить | — |
| `send` | Kod göndər | Send code | Отправить код | — |
| `serve` | Təhvil ver | Mark served | Выдать | — |
| `sessionError` | Sessiya bitib. Yenidən daxil olun. | Session expired. Sign in again. | Сессия истекла. Войдите снова. | — |
| `signIn` | Əməkdaş girişi | Staff sign-in | Вход для персонала | — |
| `signOut` | Çıxış | Sign out | Выйти | — |
| `soldOut` | Qurtarıb | Sold out | Закончилось | — |
| `stale` | Yeniləmə alınmadı. Son məlumat göstərilir. | Refresh failed. Showing the last update. | Сбой обновления. Показаны последние данные. | — |
| `start` | Hazırlamağa başla | Start preparing | Начать готовить | — |
| `table` | Masa {number} | Table {number} | Стол {number} | — |
| `ticket` | Sifariş №{id} | Order #{id} | Заказ №{id} | — |
| `title` | Resto • Mətbəx | Resto • Kitchen | Resto • Кухня | — |
| `updateError` | Status dəyişmədi. Sifarişi yenidən yoxlayın. | Status not confirmed. Check the order again. | Статус не подтверждён. Проверьте заказ. | — |
| `validation` | Nömrəni və ya kodu yoxlayın. | Check the phone number or code. | Проверьте номер или код. | — |
| `venue` | Restoran №{id} | Restaurant #{id} | Ресторан №{id} | — |
| `verify` | Daxil ol | Sign in | Войти | — |
| `wait` | {seconds} san. sonra yenidən göndər | Resend in {seconds}s | Повторить через {seconds} с | — |
| `wakeFailed` | Ekranı açıq saxlamaq mümkün olmadı. | Could not keep the screen awake. | Не удалось отключить спящий режим. | — |
