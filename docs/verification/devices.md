# P20 · Real Android telefonlarında demo sınağı

**İcraçı: Murad. Status: real cihaz qəbulu açıqdır.** Bu sənəd nəticə deyil. 2–3 fərqli Android telefonu seçin. İlk tam sınağın nəticəsini ən azı bir real telefonda Murad qeyd etdikdən sonra insan qəbulu qiymətləndirilə bilər. Emulyatoru bu cədvələ yazmayın.

## Başlamazdan əvvəl

- A: müştəri telefonu, B: mətbəx telefonu (şaquli; əlavə planşet sınağında üfüqi), C: varsa daha kiçik ekranlı və ya fərqli Android versiyalı telefon. Sonra A və B-ni dəyişin; C ilə müştəri addımlarını təkrarlayın. Mətbəx tərəfini digər telefonda açıq saxlayın.
- Hər iki tətbiq üçün eyni yoxlanmış commit-dən lokal **debug** APK və eyni təcrid edilmiş demo mühiti istifadə edin. [Pilot hazırlığı](../runbook/PILOT.md): ayrıca boş bazada son miqrasiyalar, uydurma restoran və masalar, sintetik müştəri və həmin restorana təyin olunmuş mətbəx hesabı. Yalnız icazəli ayrıca menecer hesabı varsa qiymət addımını da sınayın. Mövcud işçinin rolunu dəyişməyin.
- Kompüterdə yerli API, Redis, worker və Reverb işləsin. Telefonlardan yalnız icazəli test bağlantısı ilə eyni API-yə giriş və sağlamlıq cavabını yoxlayın. Emulyatorun 10.0.2.2 ünvanı real telefona aid deyil. QR hostu tətbiq və backend-də eyni qalmalıdır. Portları internetə açmayın. Bağlantı yoxdursa nəticəyə “bloklandı” yazın.
- LOCAL sınaq girişindən və yalnız fake sandbox ödənişindən istifadə edin. Canlı SMS, real kart, pul, mağaza build-i və çap yoxdur. Test masalarının şəxsi QR sənədini **başqa ekranda** göstərin. Kod, QR məzmunu, telefon nömrəsi, token, müştəri adı və sifariş qeydini hesabatda və ya şəkillərdə saxlamayın.

## Hər cihazda addımlar

| № | Muradın addımı | Keçmə meyarı |
|---|---|---|
| 01 | APK mənbəyini, versiyanı və tətbiq adını yoxlayın; uyğun demo build-i quraşdırıb açın. | Soyuq startda xəta yoxdur. İmza ziddiyyəti varsa dayanın, köhnə tətbiqi və məlumatını silməyin. |
| 02 | A-da qonaq kimi siyahını açın, axtarış və filtrləri sınayın. A-da sınaq müştərisi, B-də mətbəx hesabı ilə daxil olun. | Eyni restoran görünür. Mətbəx hesabı başqa restoranın sifarişlərini görmür. |
| 03 | A-da kamera icazəsini əvvəl rədd edin, sonra verin. Etibarsız kodu və ekrandakı düzgün masa QR-ını kamera ilə oxudun. | Rədd və səhv koddan sonra bərpa mümkündür. Düzgün kod menyunu, restoranı və masa nömrəsini açır. Əllə daxil etməni skan kimi saymayın. |
| 04 | Kateqoriyanı dəyişin, endirimli məhsul əlavə edin, miqdarı artırıb azaldın, sınaq qeydi daxil edin. Başqa masa QR-ı oxudub keçiddən imtina edin. | Səbət, ilkin masa və qeyd saxlanır. Məbləğ qəpik dəqiqliyi ilə uyğundur. |
| 05 | Kuponsuz sınaq sifarişi yaradın. Ödənişi açmadan ləğvi əvvəl geri götürün, sonra təsdiqləyin. | İlk seçim statusu dəyişmir, sonra “Ləğv edildi” görünür. Mətbəxə ödənişsiz bilet düşmür. |
| 06 | Eyni masada yeni sifariş verin, göndərməyə iki dəfə toxunun. Server yekununu yoxlayın. | Tarixçədə yalnız bir yeni sifariş var. Ödənişdən əvvəl mətbəxdə yeni bilet yoxdur. |
| 07 | A-da yalnız sandbox üçün “Ödənişi sınaqdan keçir” düyməsini seçin. B-də bildirişi və sifarişi izləyin. | Təkcə göndərişin qəbul edilməsi ödəniş təsdiqi deyil. Server “Ödənildi” dedikdə B-də bir bilet, doğru masa, məhsul və miqdar görünür. Səs və vizual siqnalı ayrıca qeyd edin. |
| 08 | B-də “Qəbul et” → “Hazırlamağa başla” → “Hazırdır” → “Təhvil ver” ardıcıllığını keçin. A-da hər mərhələni və tarixçəni açın. | Statuslar geriyə getmir, son vəziyyət yenidən açıldıqda qalır. İstəsəniz bir sınaq rəyi yazın, ikinci rəy yaradılmamalıdır. |
| 09 | A-da səbətə məhsul qoyun. B-də Menyu → həmin məhsul → “Qurtarıb”. A-da yeniləyin və əvvəlki səbəti göndərməyə çalışın. B-də əvvəlki mövcudluğu bərpa edin. | A-da əlavə etmək olmur, köhnə səbət itmir, yeni sifariş yaranmır. “Var” etdikdən sonra yeniləmə ilə yenidən seçilir. Kitchen rolunda qiymət/yeni məhsul idarəsi gizlidir. |
| 10 | Yalnız ayrıca səlahiyyətli menecerlə demo qiymətini dəyişib yenilənmiş menyudan yeni sifariş yaradın. Əvvəlki qiyməti bərpa edin. | Yeni sifariş yeni qiymətlədir, əvvəlki qəbz dəyişməyib. Menecer yoxdursa “sınanmadı” yazın. |
| 11 | A və B-də AZ → EN → RU seçin. Böyük sistem mətni ilə menyunu, səbəti və düymələri yoxlayın. | Mətn oxunur, idarələr əlçatandır, dil seçimi yenidən açılarkən qalır. |
| 12 | Zəif bağlantıda yeni sınaq sifarişini göndərin, cavab gəlmədən yalnız test bağlantısını qısa müddətə kəsib bərpa edin. Səbəti dəyişməyin. | Əvvəl tarixçəyə baxın. Cavab qeyri-müəyyəndirsə eyni cəhdi təkrar edin. Eyni səbətdən ikinci sifariş yaranmır. Kəsilmə alınmadısa “sınanmadı” yazın. |
| 13 | B-nin test bağlantısını kəsin, A-dan sandbox ödənişi tamamlayın, B-ni yenidən qoşun. | REST yenilənməsi itmiş bileti bir dəfə göstərir, yeni hadisələr gəlir. Gecikməni saniyə ilə yazın. |
| 14 | Hər iki tətbiqi arxa plana keçirin, bağlayıb yenidən açın; tarixçəni və mətbəx lövhəsini yoxlayın. Sonra çıxış edin. | Sessiya və serverdəki sifarişlər bərpa olunur. Yaddaşdakı səbətə güvənməyin. Çıxışdan sonra şəxsi sifarişlər və mətbəx məlumatları görünmür. |

## Muradın dolduracağı nəticələr

Hər cihaz və rol üçün ayrıca sətir əlavə edin. Nəticə: **keçdi / kəsildi / bloklandı / sınanmadı**. Qeyddə addım №, gözlənilən və faktiki davranış, təkrar sayı və varsa anonim xəta istinadını göstərin. Açıq problemə “keçdi” yazmayın.

| Tarix | Cihaz modeli | Android versiyası | Rol | Build / commit | Addımlar | Nəticə | Qeyd |
|---|---|---|---|---|---|---|---|
| | | | | | | | |
| | | | | | | | |
| | | | | | | | |
