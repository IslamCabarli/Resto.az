# P16 · İşçi menyusu

Baza: [P15 #72](https://github.com/IslamCabarli/Resto.az/pull/72), [müqavilə](../api/openapi.yaml). Müştəri menyusunun formatı dəyişmir. Yalnız tətbiqdə səlahiyyəti olan işçinin təyin olunduğu restoran redaktə edilir.

## Davranış

- GET bütün kateqoriyaları və mövcud tərcümələri, arxiv və stok vəziyyətini, real üzvlük rolunu, aktiv endirimi və hər məhsulun versiyasını qaytarır. İstifadəçi, restoran və rol sorğu gövdəsindən götürülmür. Sorğu büdcəsi işçi üzrə oxuma üçün 120/dəq, üç yazı əməliyyatı üçün birlikdə 60/dəq.
- Mətbəx yalnız `is_available` göndərir. Menecer və sahib qiymət, ad, təsvir və endirim dəyişir, yeni məhsul yaradır və arxivləyir. Kateqoriya yalnız yaratma zamanı seçilir. AZ adı məcburidir. Ad xəritəsi dəyişdiriləndə saxlanacaq bütün dilləri göndərin. Təsvir xəritəsi ayrıca əvəzlənir.
- PATCH/DELETE üçün oxunmuş versiyanı `If-Match: "1"` formasında göndərin. 412-dən sonra menyunu yenidən oxuyun; dəyişikliyi yoxlamadan təkrarlamayın. Başlıq göndərilməsə yazılar yenə tranzaksiyada ardıcıldır, lakin son yazı əvvəlkini əvəz edə bilər. POST cavabı itərsə məhsulu təkrar yaratmazdan əvvəl siyahını yoxlayın.
- Qiymət müsbət tam qəpikdir. Faiz 1–90, `null` aktiv endirimi silir; sahə yoxdursa əvvəlki endirim qalır. Yalnız həmin restoranın həmin məhsul üzrə hazırda aktiv təklifləri əvəzlənir. Yeni endirim növbəti dəyişikliyə qədərdir (mövcud məcburi bitmə sahəsi: 9999-12-31). Gələcək təkliflər qalır. Ən yüksək aktiv endirim, tam qəpiklə yuvarlaqlaşdırma və əvvəlki sifariş qiymətləri qorunur.
- Qurtarmış məhsul menyuda və axtarışda qalır, sifariş verilmir (422, `errors.items`). T05 qaydasına görə onun aktiv endirimi görünə bilər. Arxivlənmiş məhsul yalnız işçi siyahısında və köhnə sifarişlərdə qalır; müştəri menyusu, axtarış, endirim nişanı və büdcədən çıxır. Menyu üçün tətbiq səviyyəsində server keşi yoxdur; büdcəni mövcud T06 trigger-i yeniləyir.
- Yazı ilə eyni tranzaksiyada `menu_item_audits` cədvəlinə işçi, restoran, məhsul, əməliyyat, vaxt, versiya və əvvəlki/yeni dəyərlər yazılır. Təkrar arxiv əməliyyatı ikinci qeyd yaratmır. Audit yazılmasa bütün dəyişiklik geri qayıdır.

## Avtomatik sübutlar

Mənbə: `d200cef8cf09ca31b6d25a458d8584a7879a4e4f`. Laravel 13, PHP 8.4.28, Composer 2.11.3.

- İlk sınaqda sxemin köhnə sütun siyahısı və test sorğusunun dil seçimi ilə bağlı iki uyğunsuzluq aşkar edildi. Yeni sütunları, audit indekslərini və FK-ları dəqiq yoxlayan testlər əlavə edildi. Köhnə sifarişin AZ adını yoxlayan test artıq açıq şəkildə AZ dilində sifariş yaradır.
- Yekun: 922 backend testi, 12 948 yoxlama. [StaffMenuTest](../../backend/tests/Feature/StaffMenuTest.php) icazə, səhv restoran, köhnə versiya, məbləğ, endirimlər, tərcümə, arxiv, axtarış və səbətdə qurtaran məhsulu yoxlayır. Süni audit xətasında qiymət, versiya, tərcümə, büdcə və endirim geri qaytarıldı. Bu sınaqlar ayrıca SQLite yaddaş bazasındadır, paralel PostgreSQL testi deyil.
- Pint 216 fayl, Composer strict validate, iki keşsiz audit və dev-stack yoxlaması keçdi. Flutter asılılıq kilidləri, iki tətbiqin dil generasiyası, üç analiz və müştəri 244, mətbəx 21, ortaq paket 9 test keçdi. Node 26, Python 2 test keçdi. OpenAPI dəyişməyib.
- Ümumilikdə 19 miqrasiya ilə ayrıca `bash infra/staging/deploy.sh --rehearse`: 8 xidmət, daxili HTTPS, restoran idxalı, 7 masa üçün məxfi QR PDF, monitorinq, worker/Reverb restartı, PostgreSQL bərpası (2 sınaq sətri, 3500 qəpik), 5 saxlama yoxlaması, dəyişdirilmiş nüsxənin rəddi və təmizlik keçdi. İctimai yerləşdirmə və ya uzaq bərpa deyil.

- P14 sınağının təkrarı: ayrıca HTTPS/WSS mühitində 5 ssenari keçdi. Production rejimi yalnız oxudu; uyğun olmayan mühit və deaktiv SMS cəhdləri gözlənilən mərhələdə dayandı. Lokal və sınaq adapterli staging rejimlərində iki sandbox sifarişi mətbəxə çatdı (2 ödəniş qeydi, 2 hesablaşma qeydi, 0 qalan müştəri sessiyası). Real provayder istifadə olunmadı.

## PostgreSQL və paralel dəyişiklik

Ayrıca PostgreSQL/PostGIS 16, Redis və iki HTTP prosesi. 19 miqrasiya, boş son miqrasiyanın geri qaytarılması və təkrar tətbiqi keçdi. Yalnız sınaq mühitində yaradılmış işçi hesablarından istifadə olundu; ilkin istifadəçilər dəyişmədi. 64 HTTP sorğusu: 22×200, 3×201, 3×204, 2×401, 14×403, 1×409, 2×412, 17×422. 7 büdcə yoxlaması, 6 audit qeydi və arxiv davranışı gözlənildiyi kimi oldu. Təcrid edilmiş resurslar silindi.

1. 3600 qəpiklik məhsul üçün sifariş yaradıldı. Qiymət 4002 qəpiyə, endirim 25%-ə dəyişdi; növbəti vahid qiyməti 3002 qəpik oldu. İki sifarişin donmuş sətirləri dəyişmədi. Məhsul qurtaranda yeni sifariş 422 aldı.
2. Sahib və menecer eyni versiya ilə eyni məhsula ayrı qiymətlər göndərdi. Restoran sətri müvəqqəti kilidləndi; PostgreSQL iki gözləyən sorğunu eyni anda göstərdikdən sonra kilid buraxıldı. Bir cavab 200, digəri 412 oldu; yalnız qalibin dəyişikliyi saxlandı.

## Kataloq və sifariş yükü

P16-nın siyahı, menyu və sifariş sorğularını ayrıca `infra/load/run.py` ilə yoxladıq. Bir lokal k6 sınağı: 200 virtual istifadəçi, 600 tam axın, 1800 HTTP sorğusu, 0 xəta. HTTP p95 984,57 ms, axın p95 2739,05 ms. SQL nəticəsi `600|200|5|30|600`; resurslar silindi. Bu, menyu redaktorlarının paralel sınağı və ya server tutumu zəmanəti deyil.

## Asılılıq yoxlaması

İlk [#73 CI](https://github.com/IslamCabarli/Resto.az/actions/runs/51944051059) sonradan dərc edilmiş iki Carbon xəbərdarlığına görə dayandı. [#74](https://github.com/IslamCabarli/Resto.az/pull/74) yalnız Carbon kilidini 3.17.0-a yenilədi. Yenilənmiş develop ilə adi merge-dən sonra bütün backend və Flutter yoxlamaları, Node/Python sınaqları və yuxarıdakı 64 HTTP, o cümlədən paralel yazı yenidən keçdi. Deploy, k6 və HTTPS/WSS ölçmələri ilkin P16 mənbəyinə aiddir.

## Sınaq sərhədi

Əsas bazaya tətbiq edilməyib. P11, P13 və P16 miqrasiyaları üçün hədəfi, ehtiyat nüsxəni və `migrate:status` nəticəsini yoxlayıb yalnız razılıqdan sonra davam edin. Yeni kodu köhnə sxem üzərində işlətməyin. Mövcud miqrasiyalar dəyişdirilməyib. Mobil axın və səbət ekranı P17-də ayrıca yoxlanır.
