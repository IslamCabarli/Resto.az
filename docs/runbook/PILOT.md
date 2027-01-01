# Pilot əməliyyatları

Əmrlər hazır backend konteynerində, tətbiq qovluğunda işləyir. Yalnız etibarlı operatora terminal girişi verin. Demo, ödəniş sınağı və real restoran məlumatlarını eyni bazada qarışdırmayın. Bu təlimat real pul köçürməsi və ya bank qaytarışı etmir.

## Bir əmrlə yerli təqdimat

Boş, ayrıca hazırlanmış LOCAL bazada miqrasiyaları tətbiq edin. `QR_HOST` müştəri tətbiqində və backend-də eyni olmalıdır. HTTPS hostu həm tətbiqdə, həm PDF-də yoxlayın. LOCAL sınağında real SMS provayderindən istifadə etməyin.

```sh
php artisan pilot:demo
```

- Bir uydurma **Demo Nar Bağı**, AZ/EN/RU menyu, 4 kateqoriya, 28 yemək/içki, 3 endirim, 6 masa və yalnız mətbəx səlahiyyətli bir sınaq əməkdaşı yaradır. Administrator və ya menecer təyin etmir. Real restoranın qeydiyyatı üçün [GO_LIVE](GO_LIVE.md) qaydasından istifadə edin.
- Nəticə restoran nömrəsi və `storage/app/restaurant-print/` altında yeni şəxsi PDF yoludur. Faylı yalnız səlahiyyətli şəxsə verin. Repozitoriyaya, PR-a, ictimai linkə, loga və ya ümumi diskə qoymayın. QR host dəyişəndə köhnə kartları yığın və yenidən çap edin.
- Təkrar icra uyğun məlumatı və tokenləri saxlayır, yeni PDF yaradır. Uyğunsuz qeydləri əvəz etmir. PDF yazılması məlumatların yaradılmasından sonrakı addımdır: ixrac alınmasa ayarları və qovluq icazələrini düzəldib yenidən işlədin. Endirimlər ilk yaradılmadan təxminən 30 gün sonra bitir. Köhnə məlumatı silməyin və tarixi dəyişməyin; yeni, ayrıca sınaq bazası hazırlayın.

## Qapalı staging: mətbəx əməkdaşı

Yalnız səlahiyyətli operator, etibarlı interaktiv terminal və **ayrıca ayrılmış sintetik nömrə**. Telegram test qrupu və `SMS_ALLOWLIST` məhdudlaşdırılmalı, hər iki API nüsxəsində eyni olmalıdır. `APP_ENV=staging`, `PAYMENT_DRIVER=fake`, `SMS_DRIVER=telegram` tələb olunur. Nömrəni arqumentə, əmr tarixçəsinə, biletlərə və ya jurnala yazmayın. Əmrlər SMS və OTP göndərmir.

```sh
# API konteynerinin daxilində. 1-i təsdiqlənən aktiv restoranın ID-si ilə əvəz edin.
php artisan pilot:kitchen 1
# Yalnız əvvəlcədən təsdiqlənmiş YENİ işçi, etibarlı backup və ayrıca icazə ilə:
php artisan pilot:kitchen 1 --create
```

Birinci əmr yalnız təyinatı yoxlayır. Nömrəni gizli sorğuda tam `+994…` formatında daxil edin. Yaradılma əmri nömrə artıq istifadədədirsə (hətta `guest` + `kitchen` uyğunsuzluğunda), aktiv OTP varsa və ya təsdiq verilməyibsə imtina edir. O, yeni `staff` istifadəçisini, onun restoranını və yeganə `kitchen` üzvlüyünü bir tranzaksiyada yazıb yenidən yoxlayır. Mövcud hesabı dəyişmir. `User::create` ilə `role` və `restaurant_id` toplu təyinatına güvənməyin: bu sahələr `Fillable` siyahısında deyil. İcazələri zəiflətməyin, uyğunsuzluğu ayrıca araşdırın.

Yoxlamanı təkrar edin. Tətbiqdə həmin test hesabının öz OTP-si ilə daxil olub canlı sifarişin görünməsi və status dəyişikliklərini ayrıca sınayın. Uğurlu konsol yoxlaması telefonda giriş və ya canlı bildiriş sübutu deyil.

## Mühasibat CSV-si

```sh
# Əvvəlcə uyğun restoran ID-si və tarix aralığını yoxlayın.
php artisan payouts:summary 7 --from=2026-12-01 --to=2026-12-31
# Şəxsi qovluqda, mövcud faylı əvəz etmədən:
(umask 077; set -C; php artisan payouts:summary 7 --from=2026-12-01 --to=2026-12-31 --csv > payouts-7-202612.csv)
```

Yalnız çıxış kodu 0 olduqda faylı qəbul edin. Xaricdən `docker compose exec` istifadə olunarsa `-T` verin. Hər iki tarix Bakı vaxtı ilə daxildir; tarixlərsiz bütün dövrün yekunudur. Sifariş yox, mühasibat yazısının vaxtı əsasdır. CSV-də başlıq və üç sətir var: `originals`, `reversals`, `net`. Sonuncu orijinaldan əks yazıların çıxılmasıdır. Geri ödəniş sonrakı günə düşərsə həmin günün xalis dövriyyəsi mənfi ola bilər. Məbləğlər tam AZN qəpikləridir. Komissiya hər ödəniş üzrə aşağı yuvarlaqlaşdırılır; kuponu platforma maliyyələşdirir. Hesabatı bank ödənişi kimi şərh etməyin. Böyük identifikator və məbləğləri elektron cədvələ mətn kimi idxal edin.

## Əl ilə tam geri ödəniş — yalnız sandbox

1. Restoranın cari sahibi və ya meneceri sifarişi, səbəbi və tam məbləği təsdiqləyir. Növbətçi səlahiyyətli operator bunu ayrıca təsdiq kanalı ilə yoxlayır. Əmrdəki `--approved-by` daxili istifadəçi nömrəsidir, şəxsiyyət yoxlaması deyil. Operatorun kimliyi serverin fərdi giriş jurnalında, restoran təsdiqi ayrıca qorunan əməliyyat qeydində saxlanmalıdır. Mətbəx işçisinə terminal və geri ödəniş səlahiyyəti verməyin.
2. Yalnız `paid` və `accepted`, hazırlıqdan əvvəl, uğurlu `fake` ödəniş və hələ `pending` olan uyğun ilkin hesablaşma yazısı. Səbəb yalnız `unavailable`, `duplicate` və ya `guest_request`. `cancelled` sifarişi avtomatik geri ödənmiş saymayın. Hazırlanan, təqdim edilən, tamamlanan, ləğv olunan, artıq qaytarılan və ya hesablaşması bitən sifarişlər ayrıca araşdırılır. Məbləği, statusu və ya jurnalı SQL ilə dəyişməyin.
3. Operator nömrələri yoxladıqdan sonra, yalnız LOCAL və ya səlahiyyətli staging mühitində, uyğun miqrasiya tətbiq edildikdə nümunədəki nömrələri əvəz edir:

```sh
php artisan pilot:refund 7 123 --approved-by=42 --reason=unavailable --confirm-sandbox
```

4. Əmr təyinatı və restoran üzvlüyünü yenidən yoxlayır. Eyni tranzaksiyada ödəniş və sifariş `refunded` olur, loyallıq və əks hesablaşma yazılır, `sandbox_refunds` jurnalında ödəniş, restoran, təsdiqləyən şəxs və rolu, əvvəlki status, səbəb, qaytarılan qəpik və UTC vaxtı saxlanılır. Bu jurnal yalnız uğurlu əl ilə icralara aiddir. Ödəniş üzrə maksimum bir qeyd ola bilər. Eyni əmrin təkrarı ikinci qaytarış yaratmır. Qismən qaytarış, kuponun yenidən verilməsi, bank API-si və real ödəniş dəstəyi yoxdur.
5. Bağlantı qırılsa kor-koranə təkrar etməyin. Səlahiyyətli operator parametrli, yalnız oxuma sorğusu ilə yoxlayır:

```sql
SELECT p.order_id, p.status, j.approved_by, j.approver_role, j.prior_status,
       j.reason, j.amount_minor, j.created_at
FROM sandbox_refunds j JOIN payments p ON p.id = j.payment_id
WHERE j.restaurant_id = :restaurant AND p.order_id = :order;
```

## Mətbəx planşeti

Növbə başlayanda səsi, bildiriş kanalını, ekran kilidini və şəbəkəni yoxlayın. Canlı bağlantı kəsilən kimi işarə və lokallaşdırılmış mətn dəyişir. REST yoxlaması 5 saniyəlik intervalla davam edir. 8 saniyə sonra yenidən sorğu göndərilir; yalnız uğurlu REST cavabından sonra özəl kanala yenidən qoşulmaq mümkündür. Yeniləmə də alınmasa son məlumat köhnə kimi işarələnir və status dəyişikliyi dayandırılır. `401/403`, çıxış və arxa plana keçid məxfi lövhəni gizlədir. Ekran oyaq saxlama yalnız açıq lövhə üçündür.

Sınaq: canlı əlaqəni kəsin, yeni ödənmiş sifarişin sorğu ilə bir dəfə banner/səs yaratdığını, əlaqə bərpa olunanda təkrarlanmadığını yoxlayın. Hər növbədən əvvəl real planşetdə səsin eşidilməsini və ekranın yatmamasını təsdiqləyin. Widget sınağı və əvvəlki Android emulyatoru bu fiziki yoxlamanı əvəz etmir.
