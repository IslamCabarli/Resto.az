# P17 — restoran menyusu · 2026-12-26

Mənbə: 7f5a0270ce62d944373a9b259e1271738cab2d7b. P16 sxemli birdəfəlik PostgreSQL/PostGIS, Redis, PHP 8.4 və yerli API. İki eyni vaxtda işləyən Android API 36 emulyatoru: müştəri 1080×2400, restoran 1600×1000. Hər ikisi debug, şəxsi telefon deyil.

| Addım | Nəticə |
| --- | --- |
| Müştəri masaya bağlı səbətdən ilk sifarişi yaratdı | 451 qəpik, əvvəlki səbət nüsxəsi növbəti yoxlama üçün saxlandı |
| Menecer «Qurtarıb» seçdi; müştəri menyunu yenilədi | «Hazırda yoxdur», əlavə etmək üçün + düyməsi yoxdur |
| Əvvəlki səbət checkout-a göndərildi | Sifariş rədd edildi, lokallaşdırılmış xəbərdarlıq göstərildi, səbətdə 1 məhsul qaldı |
| Menecer 17,03 daxil etdi, «Var» seçdi | Yeni menyudan sifariş 1703 qəpik; birinci sifariş təkrar GET zamanı yenə 451 qəpik |
| SQL və test nəticəsi | Cəmi 2 sifariş: 451,1703; 3 update auditi (versiya 2,3,4); 0 ödəniş. Hər iki Flutter testi keçdi. |

## Təkrar yoxlama

1. Yalnız boş, ayrıca lokal baza yaradın, miqrasiyaları tətbiq edin və RestaurantDemoSeeder-i işlədin. Birinci restoran, masa və ilk mövcud məhsulun ID-si 1 olmalıdır. Bu restorana ayrıca sintetik staff/manager üzvü və yeni qonaq istifadə edin. SMS log, payment/push none. Mövcud istifadəçinin rolunu dəyişməyin.
2. Lokal API-ni 127.0.0.1:18172, yalnız mərhələ adlarını qəbul edən koordinasiya xidmətini 127.0.0.1:18173 üzərində başladın. Sıra: ordered → hidden → rejected → updated → verified. Hər ad üçün POST /ad növbəti addımı qeyd edir (204), GET /ad qeyd olunubsa 204, əks halda 202 qaytarır. Xidmətə şəxsi məlumat ötürülmür.
3. Hər tətbiqdən integration_test/p17_menu_device_test.dart hədəfli debug APK hazırlayın. Dart defines: API_BASE_URL=http://10.0.2.2:18172/api/v1/, P17_ISOLATED=true və hər biri üçün uyğun sintetik P17_TEST_PHONE. İki ayrı emulatora qurun və birlikdə başladın. Hər iki PASS işarəsini, Flutter yekununu və SQL nəticələrini yoxlayın. Yalnız bu sınağın resurslarını silin.

İlk cəhdlərdə başlatma skriptinin proses yoxlaması, daha sonra ekran xaricindəki saxlama düyməsinin gec yaradılması sınağı dayandırdı. Proses yoxlaması düzəldildi, qısa forma tam qurulan sürüşən sütuna keçirildi. Son nəticələr təzə bazada başdan sona uğurlu keçidə aiddir. Emulyatorlar və müvəqqəti konteynerlər dayandırıldı, sınaq resursları silindi.

## Əlavə yoxlama və sərhəd

Flutter analyze, kilidlər, hər iki dil generatoru və 245 müştəri + 34 restoran + 9 ortaq test keçdi. AZ/EN/RU kitchen rolu yalnız mövcudluğu dəyişir. Widget testləri: owner/manager, qiymət, endirim, arxiv, offline, 403/409/412/422, iki toxunuş, gecikmiş cavab. Backend 922 test / 12948 təsdiq, Pint, Composer validate və hər iki təzə audit, stack, Node 26 və Python 2 keçdi.

Menyu avtomatik yayımlanmır: müştəri yeniləyir. Server qiyməti əsasdır. Qeyri-müəyyən yazı avtomatik təkrarlanmır. Kamera, canlı SMS, ödəniş, fiziki planşet və release bu sınağa daxil deyil. Daimi bazada yeni miqrasiyalar tətbiq edilmədi.
