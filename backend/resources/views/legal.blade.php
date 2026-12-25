<!doctype html>
<html lang="az">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="robots" content="noindex">
    <title>Resto · {{ $page === 'privacy' ? 'Məxfilik' : 'İstifadə şərtləri' }}</title>
    <style>
        body { max-width: 42rem; padding: 1.25rem; margin: auto; font: 1rem/1.6 system-ui, sans-serif; color: #173a30; background: #f7f8f2; }
        a { color: #125c45; padding: .4rem 0; }
        nav { display: flex; flex-wrap: wrap; gap: 1rem; }
        section { border-top: 1px solid #bdd6c5; margin-top: 2rem; }
    </style>
</head>
<body>
    <h1>Resto</h1>
    <nav><a href="#az">Azərbaycan dili</a><a href="#en" lang="en">English</a><a href="#ru" lang="ru">Русский</a></nav>
    <section id="az" lang="az">
        <h2>{{ $page === 'privacy' ? 'Məxfilik' : 'İstifadə şərtləri' }}</h2>
        <p><em>Daxili sınaq üçün layihə. Hüquqi təsdiq gözlənilir.</em></p>
        @if ($page === 'privacy')
        <p><strong>Axtarış.</strong> Restoranlara hesab açmadan baxa bilərsiniz. Resto axtarış sözlərini, filtrləri və seçdiyiniz dili serverə göndərir. Server sorğuları qəbul etmək və onların tezliyini məhdudlaşdırmaq üçün IP ünvanınızı emal edir. “Yaxınımda” funksiyasını seçib icazə versəniz, həmin anda alınan koordinatlar yaxınlıqdakı məkanları tapmaq üçün sorğulara əlavə edilir. Resto arxa planda məkanınızı izləmir.</p>
        <p><strong>Kamera və sifariş.</strong> Kamera masanın QR kodunu oxumaq üçündür. Tətbiq masanı müəyyən etmək üçün serverə kameranın görüntüsünü deyil, koddan alınan identifikatoru göndərir. Məkan və kamera icazələrini cihazın ayarlarından dəyişə bilərsiniz. İcazə verməsəniz də, menyulara baxa bilərsiniz. Sifariş yaradıldıqda restoran, masa, yeməklər, say, qeydlər, qiymətlər, vaxt və status hesabınızla əlaqələndirilir. Müvafiq restoranın səlahiyyətli əməkdaşları sifarişi, o cümlədən mətbəxə yazdığınız qeydləri görə bilirlər. Qeydlərə məxfi məlumat yazmayın.</p>
        <p><strong>Hesab və rəylər.</strong> Giriş zamanı telefon nömrəsi, birdəfəlik kodun yoxlanması və sessiya məlumatları emal edilir. Ad və dil seçimi profilinizdə saxlanıla bilər. Rəy yazsanız, görünən adınız, verdiyiniz bal, şərhiniz və tarix ictimai olur. Sifariş tarixçəsi, bonuslar, kuponlar və sınaq ödənişinin məbləği, üsulu, statusu və istinad nömrəsi sistemdə saxlanılır. Sınaqda real pul köçürülmür və kart məlumatı tələb edilmir. Real SMS xidməti aktiv deyil.</p>
        <p><strong>Cihaz və seçimləriniz.</strong> Tətbiq cihazın qorunan yaddaşında giriş məlumatını, dili və təkrar ödəniş cəhdini tanımaq üçün texniki açarı saxlaya bilər. Səbət tətbiqin yaddaşındadır. Xəritə, zəng və xarici şəkil xidmətləri ayrıca məlumat emal edə bilər. Hesabdan çıxmaq serverdəki tarixçəni silmir. Məlumatlarınıza baxmaq, düzəliş və silinmə tələbi üçün müraciət ünvanı: <strong>[təsdiqlənəcək]</strong>. Saxlama müddətləri: <strong>[təsdiqlənəcək]</strong>.</p>
        <p><strong>Hesabı silmək.</strong> Profil → Hesabı sil seçin və təsdiqləyin. Əvvəlcə ödənişin və xidmətin tamamlanmasını gözləyin. Bütün sessiyalar bağlanır; telefon, ad, rəy mətni və sifariş qeydləriniz əsas sistemdən silinir. Bal, mühasibat üçün daxili nömrə ilə əlaqəli sifariş, ödəniş və bonus qeydləri saxlanılır. Eyni nömrə ilə yenidən giriş yeni hesab yaradır. Ehtiyat nüsxələrin saxlanma müddəti hələ təsdiqlənməyib.</p>
        <a href="/terms#az">İstifadə şərtləri</a>
        @else
        <p><strong>Sınaq rejimi.</strong> Resto restoranlara baxmaq, masa kodunu oxumaq və sifariş axınını sınaqdan keçirmək üçündür. Yalnız icazə verilən sınaq hesabından və masadan istifadə edin. Nümunə menyular real satış təklifi deyil.</p>
        <p><strong>Sifarişlər.</strong> Restoranı, masanı, məhsulları və məbləği təsdiqdən əvvəl yoxlayın. Allergiya və tərkib barədə birbaşa restoranla danışın. Sınaq ödənişləri pul köçürmür. Hesabı silmək sifarişi ləğv etmir və geri ödəniş yaratmır.</p>
        <p><strong>Məsuliyyətli istifadə.</strong> Giriş kodunu paylaşmayın. Rəydə, adda və qeydlərdə şəxsi və ya üçüncü şəxslərə aid məxfi məlumat yazmayın. Dəstək, şikayət və geri ödəniş qaydaları ictimai buraxılışdan əvvəl təsdiqlənməlidir.</p>
        <a href="/privacy#az">Məxfilik</a>
        @endif
    </section>
    <section id="en" lang="en">
        <h2>{{ $page === 'privacy' ? 'Privacy' : 'Terms of use' }}</h2>
        <p><em>Internal pilot draft. Legal review pending.</em></p>
        @if ($page === 'privacy')
        <p><strong>Discovery.</strong> Browsing does not require an account. Resto sends search terms, filters and language preferences to its server. The server processes your IP address to handle requests and apply rate limits. If you select Near me and grant permission, the app includes a one-time location reading in nearby searches. Resto does not track your location in the background.</p>
        <p><strong>Camera and ordering.</strong> The camera reads your table QR code. Resto sends the identifier from the code, not camera frames, to its server to identify the table. Change camera and location permissions in device settings. You can browse without them. When you order, the restaurant, table, items, quantities, notes, prices, timestamps and status are linked to your account. Authorized staff at that restaurant can see the order, including kitchen notes. Keep sensitive information out of notes.</p>
        <p><strong>Account and reviews.</strong> Signing in uses a phone number, one-time code verification and session information. Your profile can store your name and language. Posting a review makes your display name, rating, comment and date public. The system stores order history, loyalty credits, coupons and simulated payment amounts, methods, statuses and references. The pilot does not transfer money or request card details. Live SMS is not enabled.</p>
        <p><strong>Device and choices.</strong> The app can store access information, language and a technical identifier for retried payment attempts in secure device storage. The cart is held in memory. Map, dialer and external image services may separately process data. Signing out does not erase server history. Contact for access, correction and deletion requests: <strong>[to be confirmed]</strong>. Retention periods: <strong>[to be confirmed]</strong>.</p>
        <p><strong>Deleting your account.</strong> Choose Profile → Delete account and confirm. Wait for pending payments and service to finish first. All sessions are revoked. Your phone number, name, review text and order notes are removed from the active system. Ratings, orders, payments and reward records remain linked to an internal ID for accounting. Signing in again with the same number creates a new account. Backup retention is pending approval.</p>
        <a href="/terms#en">Terms of use</a>
        @else
        <p><strong>Pilot scope.</strong> Resto is for browsing restaurants, scanning table codes and testing orders. Use only authorized test accounts and tables. Demo menus are not offers for sale.</p>
        <p><strong>Orders.</strong> Check the venue, table, items and total before confirming. Discuss allergens and ingredients directly with the restaurant. Simulations do not transfer money. Deleting your account does not cancel orders or initiate refunds.</p>
        <p><strong>Responsible use.</strong> Keep login codes private. Do not include private information about yourself or others in names, reviews or notes. Support, complaint and refund procedures require approval before public release.</p>
        <a href="/privacy#en">Privacy</a>
        @endif
    </section>
    <section id="ru" lang="ru">
        <h2>{{ $page === 'privacy' ? 'Конфиденциальность' : 'Условия использования' }}</h2>
        <p><em>Черновик для внутреннего пилота. Ожидается проверка юристом.</em></p>
        @if ($page === 'privacy')
        <p><strong>Поиск.</strong> Просматривать рестораны можно без аккаунта. Resto передаёт серверу поисковые запросы, фильтры и выбранный язык. Сервер обрабатывает IP-адрес для выполнения запросов и ограничения их частоты. Если выбрать «Рядом» и дать разрешение, приложение однократно определит координаты и добавит их к запросам поиска поблизости. Resto не отслеживает геопозицию в фоновом режиме.</p>
        <p><strong>Камера и заказы.</strong> Камера считывает QR-код столика. Для определения столика приложение передаёт серверу идентификатор из кода, а не изображение с камеры. Разрешения камеры и геопозиции можно изменить в настройках устройства. Для просмотра меню они не нужны. При заказе с аккаунтом связываются ресторан, столик, блюда, количество, примечания, цены, время и статус. Уполномоченные сотрудники этого ресторана видят заказ и пожелания кухне. Не указывайте в них конфиденциальные данные.</p>
        <p><strong>Аккаунт и отзывы.</strong> При входе обрабатываются номер телефона, данные проверки одноразового кода и сеанса. В профиле могут храниться имя и язык. При публикации отзыва ваше отображаемое имя, оценка, комментарий и дата становятся общедоступными. Система хранит историю заказов, начисления, купоны, суммы, способы, статусы и идентификаторы тестовых платежей. В пилотной версии деньги не переводятся, данные карт не запрашиваются. Отправка реальных СМС не подключена.</p>
        <p><strong>Устройство и выбор.</strong> Приложение может хранить в защищённом хранилище устройства данные входа, язык и технический идентификатор повторной попытки оплаты. Корзина находится в оперативной памяти. Карты, приложения для звонков и внешние сервисы изображений могут обрабатывать данные отдельно. Выход из аккаунта не удаляет историю на сервере. Контакт для запросов на доступ, исправление и удаление: <strong>[будет подтверждён]</strong>. Сроки хранения: <strong>[будут подтверждены]</strong>.</p>
        <p><strong>Удаление аккаунта.</strong> Выберите «Профиль» → «Удалить аккаунт» и подтвердите. Сначала дождитесь завершения платежа и обслуживания. Все сеансы отзываются. Номер телефона, имя, тексты отзывов и примечания к заказам удаляются из основной системы. Оценки, заказы, платежи и бонусы остаются связаны с внутренним идентификатором для учёта. При повторном входе с тем же номером создаётся новый аккаунт. Срок хранения резервных копий ещё не утверждён.</p>
        <a href="/terms#ru">Условия использования</a>
        @else
        <p><strong>Пилотная версия.</strong> Resto предназначен для поиска ресторанов, сканирования кодов столиков и проверки заказов. Используйте только разрешённые тестовые аккаунты и столики. Демо-меню не является предложением о продаже.</p>
        <p><strong>Заказы.</strong> Перед подтверждением проверьте ресторан, столик, блюда и сумму. Обсудите аллергены и состав с рестораном напрямую. Тестовые платежи не переводят деньги. Удаление аккаунта не отменяет заказ и не инициирует возврат.</p>
        <p><strong>Ответственное использование.</strong> Не передавайте коды входа. Не включайте в имя, отзывы и примечания конфиденциальные данные о себе или других. Порядок поддержки, подачи жалоб и возвратов нужно утвердить до публикации.</p>
        <a href="/privacy#ru">Конфиденциальность</a>
        @endif
    </section>
</body>
</html>
