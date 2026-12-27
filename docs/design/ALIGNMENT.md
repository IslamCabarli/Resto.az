# P21 · Maketlər və işləyən ekranlar

**2026-12-27 · Flutter mənbəyi:** `46a9a92624eca51a82bfe64f341271312e01a12e`. [Təsdiqlənmiş istiqamət](README.md) və [səkkiz maket](overview.png) ilə müqayisə. Aşağıdakı cədvəl ekran kodunun müqayisəsidir; ayrıca emulyatorda açılmış görünüşlər sonda göstərilir. Yeni marşrut yaradılmayıb.

| Tətbiq və ekran | Maketdən fərq | Düzəliş və ya fərqin saxlanma səbəbi |
| --- | --- | --- |
| Müştəri · açılış | Maketlərdə ayrıca splash yoxdur | T24-dəki R/çəngəl və yarpaq saxlanıldı; başqa loqo yaradılmadı. |
| Telefon / OTP · 01 | Telefon formasında illüstrasiya yox idi. Qonaq düyməsi və dil seçimi girişdə deyil. | Yer olduqda maketdəki boşqab göstərilir. Qısa ekranda və iri mətndə forma üstün tutulur. Açılış onsuz da qonaq rejimidir. Kod ayrı addımda qalır. |
| Kəşf və axtarış · 02 | Şəkilsiz kartda ümumi ikon, endirim aşağıda idi. Alt naviqasiya əvəzinə profil, QR və səbət əməliyyatları var. | 24 px kənar, dairəvi kart, orijinal həndəsi boşqab, örtükdə endirim nişanı və yaşıl başlıq. Siyahı yalnız endirimin mövcudluğunu deyir; faiz uydurulmur. Mövcud keçidlər saxlanıldı. |
| Filtrlər, dil, məkan · 02/08 | Sabit büdcə çipləri yerinə filtr paneli və dil siyahısı var. | Aktiv/passiv çip rəngləri, forma və düymə üslubu ortaqdır. Sərbəst büdcə aralığı və könüllü GPS icazəsi itirilmədi. |
| Restoran və rəylər · 03 | Şəkil bütün eni tuturdu; nümunə rəyi əvəzinə siyahı var. | Örtük 24 px kənar və 20 px radiusla göstərilir. Həqiqi rəylər, boş hal, zəng və xəritə əməliyyatları saxlanıldı. |
| Masa QR və səbət dəyişikliyi | 04/05 artıq masa tanınandan sonrakı vəziyyətdir. | Vahid skan ikonu, mövcud kamera icazəsi, səhv və dəyişiklik təsdiqi. QR həll olunmayıbsa masa nömrəsi göstərilmir. |
| Menyu · 04 | Standart çiplər və kartlar, çoxsaylı kateqoriya, şəkilsiz yeməklər. | Seçilmiş kateqoriya kontrastlıdır, digərləri üfüqi sürüşür. Qiymət, endirim, say və sabit səbət düyməsi vurğulanır. Şəkli olmayan məhsul üçün saxta foto qoyulmur. |
| Səbət · 05 | Nümunədə bağlanmış masa və təsdiq bir yerdədir. | Say, qeyd və təxmini yekun ayrı oxunur. 360 px-dən dar ekranda kənar 16 px-dir: iki qeydi redaktə etdikdən sonra ilk say düyməsinə qayıtmaq sınağı 24 px ilə pozulurdu. Masasız səbət əvvəlcə QR istəyir. |
| Sifarişin təsdiqi · 05 | Kupon və son hesab səbətdən ayrıdır. | Ortaq forma və düymələr. Kupon hesaba bağlıdır; serverin sifariş qəbzi yekun mənbədir. Təkrar cəhd və tarixçə xəbərdarlığı saxlanıldı. |
| Ödəniş və üsul paneli · 06 | Maketdə aktiv Google Pay təsviri var. | Məbləğin rəngi və çəkisi vurğulandı. Canlı provayder olmadan işlək pulqabı təqlid edilmir. Simulyasiya yalnız debug rejimindədir. |
| Sifariş / qəbz · 07 | Beş mərhələyə əlavə olaraq yaradılmış, ləğv və geri ödəmə halları var. | Vahid mərhələ ikonları və vəziyyət rəngləri; ləğv və geri ödəmə zamanı uğur xətti göstərilmir. Təsdiq və ödəniş xəbərdarlıqları qalır. |
| Rəy dialoqu · 03/07 | Yazma forması maketdə yoxdur. | Yalnız xidmət tamamlandıqda uyğun sifariş üçün mövcud dialoq qalır. Ortaq mətn sahələri və düymələr tətbiq edilir. |
| Profil və hesabın silinməsi · 08 | Sabit yaşıl kart və ayrıca kupon səhifəsi əvəzinə dinamik göstərici var. | Açıq/tünd uyğunlaşan kart, 8 px irəliləyiş zolağı və server sayğacı. Kupon seçimi sifarişdədir. Ad, dil, çıxış və silmə təsdiqi saxlanıldı. |
| Sifariş tarixçəsi · 08 | 08 yalnız keçidi göstərir. | Ortaq səthlər və şriftlər. Mövcud siyahı, boş hal və qəbz keçidi ayrıca qalır. |
| Restoran · əməkdaş girişi və giriş məhdudiyyəti | 01 qonaq üçündür; işçi maketi yoxdur. | Eyni tema və formalar. Giriş, sessiya bərpası və icazə xətası saxlanıldı; şəxsi lövhəyə qonaq keçidi yoxdur. |
| Restoran · mətbəx lövhəsi, bilet və bildiriş | 07 bir sifariş üçündür, üç sütunlu planşet üçün maket yoxdur. | Sütunların rəngi, başlıq və bildiriş ikonu ortaq temaya keçdi. Ağ bilet və açıq xəbərdarlıq fonu gecə rejimində uyğunlaşır. Sütunlar ad və ikonla da fərqlənir. |
| Restoran · menyu paneli | 04 müştəri üçündür; idarə düymələri yoxdur. | Çiplər, kart və düymələr eyni temadadır. Satış vəziyyəti, yeniləmə və rola bağlı idarəetmə saxlanıldı. |
| Restoran · məhsul redaktoru və arxiv təsdiqi | Müştəri maketində qiymət və tərcümə forması yoxdur. | Ortaq sahə və düymə üslubu. Sürüşən forma, icazələr və arxiv təsdiqi qorundu; yeni ekran yaradılmadı. |

## Yoxlamanın hüdudları

- [AppTheme](../../packages/resto_core/lib/src/core/theme/app_theme.dart) sistem şrifti, rəng cütləri, əsas ikonlar, radiuslar və ən azı 54 px əsas düymə hündürlüyünü paylaşır. Hər iki tətbiq sistem rejimini izləyir. Açıq palitra maketdəndir; tünd rejim üçün mətn və fon cütləri dəyişir.
- [Müştəri](../../apps/customer/test/design_test.dart): AZ, EN və RU × açıq/tünd × 200% mətn, 320×680; kəşf, filtr, menyu və səbət. İlk emulyator baxışında QR işarəsi fonla eyni rəngdə, seçilməyən kateqoriyalar solğun idi. Xətanı təkrarlayan testlərdən sonra qlobal ikon rəngi çıxarıldı, çipin **rəngi** seçim vəziyyətinə bağlandı. Testlər ekranda həll olunan rəngləri yoxlayır.
- [Planşet](../../apps/restaurant/test/widget_test.dart): hər iki rejim, üç dil, 1280×800 və 200% mətn, üç sütun və qeyd. [Tema testləri](../../packages/resto_core/test/design_test.dart) seçilmiş mətn/fon cütlərində ən azı 4,5:1 kontrast tələb edir. Bu, bütün cihaz və ekranların əlçatanlıq auditi deyil.
- [Doqquz yeni kadr](../release/listing.md): Android API 36 x86_64, 1080×2160, 420 dpi, yalnız oxunan müvəqqəti emulyator, müştəri debug tətbiqi. LOCAL PostgreSQL/PostGIS, Redis, 20 miqrasiya və RestaurantDemoSeeder; yalnız açıq GET sorğuları. Hər dildə siyahı → birinci restoran → əsas yeməklər → ilk iki yeməkdən bir ədəd → səbət. EN və RU seçildikdən sonra tətbiq yenidən açıldı. 2701 − 250 = 2451 qəpik, ödəniş deyil. Doqquz PNG fərqli piksel məzmununa görə və vizual yoxlandı. RU-da həmin üç görünüş əlavə olaraq gecə rejimində yoxlandı.
- P21-də real hesab, sifariş və ödəniş yaradılmadı. Mətbəx üçün yeni cihaz çəkilişi aparılmadı; [P17 iki emulyator sınağı](../../apps/restaurant/verification/p17-menu.md) ayrı sübutdur. [P20 fiziki yoxlama](../verification/devices.md), iOS və imzalı buraxılış qəbulu açıqdır.
