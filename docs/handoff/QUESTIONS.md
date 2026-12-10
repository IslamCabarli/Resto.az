# Tarixi suallar və yoxlama sərhədləri

**2026-12-10 yeniləməsi:** Cari yeganə plan `../MASTER_PLAN.md`-dir. Onun 3-cü bölməsi aşağıdakı Q1–Q8 üçün qərarları verir; qərarlar artıq Muraddadır, İslamın cavabı gözlənilmir. Aşağıdakı mətn 2026-12-05 audit tarixçəsi kimi saxlanılıb, aktiv tapşırıq və ya icazə qaydası deyil. GitHub admin/ownership verilməsi isə master planın 8-ci bölməsində ayrıca insan işi olaraq qalır.

Tarixi qeyd: 2026-12-05. `docs/api/openapi.yaml` dəyişdirilməyib. Bu fayl çatışmazlıq və asılılıqları qeyd edir; sənəddə göstərilən ödəniş/SMS/server işlərinə başlanması və ya yeni endpoint icadı demək deyil.

## Q1 — main/develop qoruması: admin müdaxiləsi lazımdır

**Status: açıq, repozitoriya sahibi/admin tələb olunur.**

- GitHub API cari hesab üçün `push=true`, `admin=false`, `maintain=false` göstərir. Merge səlahiyyəti var, qoruma ayarlarını dəyişmək səlahiyyəti yoxdur.
- `main` və `develop` üçün `protected=false`; əvvəlki `MAIN` ruleset-i də `enforcement=disabled` idi. `develop/protection` yeniləmə cəhdi HTTP 404 / Not Found qaytardı; uğurlu dəyişiklik kimi təqdim edilmir. Başqa hesabla və ya başqa yolla bu məhdudiyyət keçilməyib.
- İslam/admin hər iki branch üçün **Require a pull request before merging**, **0 required approvals**, force push və branch silinməsinin qadağan olunmasını aktiv etsin. Qaydalar Muradın öz yoxlanmış app/be PR-ını develop-a merge edə bilməsini saxlamalıdır; CODEOWNERS üçün məcburi təsdiq qoymaq bu müvəqqəti qayda ilə uyğunlaşdırılmalıdır.
- Hazırda `.github/workflows/ci.yml` yoxdur. Açıq app PR-larının status/check siyahıları boş idi; GitHub CI-nin yaşıl olduğu iddia edilmir. `infra/ci` bitəndə yalnız həqiqətən mövcud olan check adları üçün Require status checks açılmalıdır.
- Repo API-də public görünür; görünürlük dəyişdirilməyib. Hazırkı təsdiqlənmiş əngəl admin səlahiyyətidir, private/free plan məhdudiyyəti olduğu iddia edilmir.

## Q2 — be/api-base planındakı /health kontraktda yoxdur

**Status: backend tapşırığından əvvəl İslamın qərarı lazımdır.**

Plan `GET /api/v1/health` istəyir, amma hazırkı OpenAPI paths-də `/health` yoxdur. Kontrakt yalnız İslamın təsdiqlədiyi ayrıca contract işi ilə genişləndirilməlidir; read-only qaydasını pozaraq route və cavab sahələri icad edilməyib. Backend mühiti/endpoint tətbiqi bu merge tapşırığında başlanmayıb.

## Q3 — OTP verify cavabı ümumi data zərfindən fərqlidir

**Status: mövcud kontrakta uyğun implementasiya saxlanılır, backend baxışında təsdiqlənsin.**

`POST /auth/otp/verify` → `AuthToken` **top-level token və user** qaytarır; `GET /me` isə `{"data": user}` qaytarır. Backend promptundakı ümumi `{"data": ...}` qaydasını OTP verify-yə kor-koranə tətbiq etmək app-i pozar. App mövcud OpenAPI formasından istifadə edir; kontrakt dəyişdirilməyib.

## Q4 — Logout və real auth/SMS sərhədi

**Status: real backend auth gözləyir; real SMS bu mərhələdə qadağan olunmuş işdir.**

- Kontraktda logout/revoke endpoint-i yoxdur. App yalnız bu cihazın tokenini silir; server tokeninin ləğv edildiyi iddia edilmir və endpoint əlavə edilməyib.
- Prism SMS göndərmir və verilmiş OTP-ni real kod kimi yoxlamır. Real kodun vaxtı/cəhd limiti/rate limit yalnız backend hazır olanda sınaqdan keçirilə bilər.
- Backend növbəsi gələndə sabit `123456` yalnız `APP_ENV=local` üçün olmalıdır; OTP hash, 5 dəqiqə etibarlılıq, cəhd/sorğu limitləri və log məxfiliyi testlərlə yoxlanmalıdır. Real SMS provayderi qoşulmur.

## Q5 — Restoran filtrləri/səhifələmə hazırda yalnız mock müqaviləsi ilədir

**Status: be/restaurants-menu və be/search-budget gözləyir.**

Prism eyni Dolma House nümunəsini, total=42 və səhifə 2 sorğusuna da meta.page=1 qaytarır. App səhv təkrar səhifəni retry xətası ilə dayandırır; uğurlu filtrləmə və çoxsəhifəli davranış deterministic testlərdə yoxlanılıb, real backend-də yox. Yeni backend hazır olanda q, integer büdcə, cuisine, has_discount, lat/lng, sort və page/per_page/total yenidən yoxlanmalıdır. PostGIS və 200 ms hədəfi bu app yoxlamalarının nəticəsi deyil.

## Q6 — Son rəylərin server sıralaması müəyyən edilməyib

**Status: backend ilə razılaşdırılsın.**

`GET /restaurants/{restaurantId}/reviews` yalnız page parametrinə malikdir; sort və newest-first zəmanəti yoxdur. App yalnız qaytarılan birinci səhifəni created_at üzrə sıralayıb ən çox 5 rəy göstərir; bütün bazanın ən son 5 rəyi olduğu iddia edilmir. Mövcud kontraktı dəyişmədən page 1 üçün newest-first davranışı razılaşdırılsın; sənədsiz sort parametri əlavə edilməyib.

## Q7 — Qalan cihaz yoxlamaları

**Status: açıq, mövcud sübutların sərhədidir.**

- Android-də Google Maps quraşdırılmış halda, Maps söndürüləndə brauzer fallback-i, Waze olmadıqda brauzer fallback-i və dialer yoxlanılıb; zəng edilməyib.
- Quraşdırılmış real Waze, iOS/Mac və OS məkan icazəsi dialoqundakı istifadəçi seçimləri hələ ayrıca yoxlanmalıdır. Məkan uğuru əvvəlcədən verilmiş icazə və emulyatora ötürülmüş Bakı GPS nöqtəsi ilə sınanıb; imtina/sönülü xidmət/timeout halları unit/widget testlərindədir.
- Brauzer fallback-i Chrome-un first-run ekranını açıb: brauzerin başladığı sübut olunub, veb marşrutun tam göstərildiyi yox. Chrome müqaviləsi və Google location-sharing opt-in qəbul edilməyib.
- Ətraflı sübutlar `apps/customer/verification/week2-native-android.md` və `week2-detail-results.md`-dədir. Bunlar real backend/SMS/ödəniş sübutu deyil.

## Q8 — Dizaynın vizual təsdiqi

**Status: İslamın qərarı gözləyir.**

PR #8 yalnız maket/branding **təklifi** kimi merge edildi. `docs/design/README.md` statusu dəyişməyib: approved branding və shipped screens deyil. Ödəniş, səbət və digər gələcək ekranların PNG-si həmin funksiyaların hazır olması demək deyil. Logo/palet/ekran axını üçün son vizual təsdiqi İslam verir.

## Növbəti iş və dəyişdirilməyən sərhədlər

Bu sessiyanın işi mövcud PR-ları develop-a keçirmək və təhvil qeydlərini yaratmaqdır. Növbədə ilk backend işi `infra/dev-stack`-dir; Docker/PHP/Composer/PostgreSQL qurulması və backend kodu hələ başlanmayıb. Main, application ID (`az.resto.customer`), domen/QR host, real ödəniş/payout, real SMS, staging/production, mağaza hesabları və signing keystore dəyişdirilməyib. Backend-də birləşmiş migrasiya redaktə edilməyib və sirr faylı əlavə edilməyib.
