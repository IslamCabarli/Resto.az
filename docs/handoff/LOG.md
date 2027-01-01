# Resto iş jurnalı

2026-12-10-dan cari plan və qərar sahibi: Murad (`mmmurto`). Yeganə spesifikasiya `../MASTER_PLAN.md`-dir; aşağıdakı köhnə qeydlər tarixçədir. Yeni tapşırıqlar həmin planın T01–T25 ardıcıllığı ilə aparılır.

2026-12-05: Muradın göndərdiyi müvəqqəti səlahiyyət qaydası ilə açıq app PR-ları `develop`-a birləşdirildi. Bu toplu qeyd əvvəlki PR-ların təhvil tarixçəsini tamamlayır; sonrakı hər PR öz üçsətirlik qeydini əlavə etməlidir. Lokal yoxlamalar Muradın Windows kompüterində AI tərəfindən aparılıb; bunlar müstəqil insan baxışı və ya GitHub CI nəticəsi deyil.

## 2026-12-05 — PR #6, app/foundation → develop (`6e08cd6`)
- Nə edildi: Riverpod, go_router, Dio, təhlükəsiz yaddaş, AZ/EN/RU və integer qəpik infrastrukturu merge edildi: https://github.com/IslamCabarli/Resto.az/pull/6.
- Necə yoxlandı: Dəqiq PR head-i `2292b9e` üzərində Flutter 3.50.1 ilə `flutter analyze` təmiz, `flutter test` — 12 test; backend/infra/kontrakt dəyişməyib.
- İslama sual: Branch qoruması üçün admin lazımdır — QUESTIONS.md, Q1; tətbiq bazası üzrə əlavə sual yoxdur.

## 2026-12-05 — PR #7, app/auth-otp → develop (`2528ae8`)
- Nə edildi: Telefon/OTP girişi, token saxlanması, sessiyanın bərpası və cihazdaxili çıxış merge edildi: https://github.com/IslamCabarli/Resto.az/pull/7.
- Necə yoxlandı: Head `61189ee` üzərində analyze təmiz, 30 test; əvvəlki real-HTTP Prism/Android sessiya sübutları `apps/customer/verification/week1-results.md`-dədir; real SMS yoxlanılmayıb.
- İslama sual: Real auth endpoint-ləri və server token ləğvi hələ yoxdur; AuthToken cavab zərfi və logout sərhədi üçün QUESTIONS.md, Q3–Q4.

## 2026-12-05 — PR #8, app/design → develop (`6c07be0`)
- Nə edildi: Yalnız `docs/design/`: 8 mobil maket, logo/palet/ümumi görüntü və renderer dizayn təklifi kimi merge edildi: https://github.com/IslamCabarli/Resto.az/pull/8.
- Necə yoxlandı: Dəyişən yolların yalnız docs/design olması, 11 PNG-nin başlıq/ölçüləri yoxlandı; auth + design sınaq birləşməsində analyze təmiz, 30 test; tam birləşmədə 72 test.
- İslama sual: Vizual istiqamət/branding təsdiqi hələ İslamdadır; merge vizual təsdiq demək deyil — QUESTIONS.md, Q8.

## 2026-12-05 — PR #10, app/restaurant-list → develop (`be164b6`)
- Nə edildi: 400 ms axtarış, integer büdcə, mətbəx/endirim filtrləri, səhifələmə və istəyə bağlı məkan; məkan/filtr yarışları, sıralama və böyük mətn düzəlişləri merge edildi: https://github.com/IslamCabarli/Resto.az/pull/10.
- Necə yoxlandı: Head `79e5d2a` üzərində analyze təmiz, 59 test; Android/Prism ekranları və sınaq məhdudiyyətləri `apps/customer/verification/week2-list-results.md`-dədir.
- İslama sual: Real restoran axtarışı/filtrləmə/səhifələmə backend-i gözləyir; Prism filtr icra etmir və səhifə 1-i təkrarlayır — QUESTIONS.md, Q5.

## 2026-12-05 — PR #11, app/restaurant-detail → develop (`abc9883`)
- Nə edildi: Restoran məlumatları, birinci səhifədən rəylər, təhlükəsiz zəng ekranı, Maps/Waze tətbiq→brauzer keçidləri merge edildi: https://github.com/IslamCabarli/Resto.az/pull/11.
- Necə yoxlandı: Head `bf619fe` və bütün app + design sınaq birləşməsində analyze təmiz, 72 test; Android/HTTP/native sübutları `apps/customer/verification/week2-detail-results.md` və `week2-native-android.md`-dədir.
- İslama sual: Rəylərin server sıralaması və qalan iOS/quraşdırılmış Waze yoxlamaları — QUESTIONS.md, Q6–Q7; menyu məzmunu həftə 3 placeholder-ıdır.

## 2026-12-05 — PR #3, app/setup-verification bağlandı, merge edilmədi
- Nə edildi: Muradın göstərişi ilə artıq əvəzlənən README/mock sınaq PR-ı bağlandı: https://github.com/IslamCabarli/Resto.az/pull/3.
- Necə yoxlandı: Dəyişən iki fayl müqayisə edildi; smoke sınaqları və daha yeni /api/v1 mock adapteri #7-də mövcuddur; #7-nin 30 testi keçdi; #3 ayrıca merge edilmədi.
- İslama sual: Yoxdur; bu, funksional əvəzlənmə qeydi və açıq siyahının təmizlənməsidir, #3-ün merge edildiyi iddiası deyil.

## 2026-12-05 — PR #5, main → develop bağlandı, merge edilmədi
- Nə edildi: Sənəddə yanlış istiqamətli göstərilən PR merge edilmədən bağlandı: https://github.com/IslamCabarli/Resto.az/pull/5.
- Necə yoxlandı: GitHub state=closed, merged=false; `main` əvvəl və sonra `4f6a38688e59f7ef7e398ee7ac13577b200d2306` olaraq qalıb; force push və main-ə commit edilməyib.
- İslama sual: Gələcək develop → main konfliktinə ayrıca baxılmalıdır; main üzrə başqa əməliyyat aparılmayıb.

## 2026-12-05 — Köhnə remote branch-lərin təmizlənməsi
- Nə edildi: Yalnız göstərilən GitHub branch-ləri silindi: `Murad` (`1b85f56`), `app/setup` (`af5c83d`), `app/setup-verification` (`a3372ee`); başqa şəxsin branch-i dəyişdirilmədi.
- Necə yoxlandı: Silmədən əvvəl ref SHA-ları yoxlandı, Murad main-də və setup develop-da mövcuddur; API DELETE uğurlu oldu, `git ls-remote` həmin üç remote ref üçün boş qayıtdı; lokal ehtiyat branch-lər saxlanılıb.
- İslama sual: Qoruma hələ aktiv deyil: cari hesab push=true, admin=false; protection PUT 404 qaytardı — QUESTIONS.md, Q1. Backend növbəsinə başlanmayıb.

## 2026-12-05 — PR #12, app/handoff-log → develop
- Nə edildi: Hər PR üçün üçsətirlik təhvil qeydi və açıq suallar ayrıca sənəd PR-ı ilə təqdim edildi: https://github.com/IslamCabarli/Resto.az/pull/12.
- Necə yoxlandı: Birləşmiş develop üzərində analyze təmiz, 72 test; bu PR yalnız iki docs/handoff faylına toxunur; main SHA və backend/infra/OpenAPI dəyişməzliyi yoxlanıb.
- İslama sual: Əvvəl Q1-dəki admin qorumasını, sonra Q2–Q8-dəki kontrakt/dizayn/cihaz suallarını həll et; backend növbəsi hələ başlanmayıb.

## 2026-12-11 — T01, infra/dev-stack → develop
- Nə edildi: Canonical master plan və Murad ownership uyğunlaşdırıldı; Docker PHP 8.4/Composer 2.11.3, PostgreSQL/PostGIS, Redis/Predis, təhlükəsiz yeni migration və lokal cache/queue yoxlama aləti əlavə edildi; Laravel 13.46.0-a yeniləndi.
- Necə yoxlandı: Təmiz checkout, yeni env/vendor/volume-lar; PHP 11 test/27 assertion, Pint 30 fayl; real DB/PostGIS/cache/queue və HTTP 200; ayrı probe DB-də rollback geometry-ni qorudu; Composer validate və istisnasız installed/locked audit 0; Flutter analyze təmiz, 72 test keçdi.
- Qeyd/növbəti sərhəd: T02 yeni söhbətdədir; app/OpenAPI və əvvəlki migration-lar dəyişməyib, real SMS/ödəniş yoxdur. Mövcud app widget testində qeyri-fatal hit-test xəbərdarlığı görünür; GitHub admin/branch protection ayrıca insan addımıdır.

## 2026-12-11 — T02 contract/health-logout → develop
- Nə edildi: Additive public GET /health və bearer POST /auth/logout kontraktı, health status sxemi və 21-case mock smoke; Muradın göstərişi ilə ardıcıl task-lar eyni söhbətdə saxlanılır, ayrıca branch/PR və scope qaydaları dəyişmir.
- Necə yoxlandı: Redocly 2.90.0 lint exit 0 (29 warning: 28 baseline + public health 4xx recommendation); bütün köhnə path/component-lər semantik olaraq dəyişməzdir; ayrıca loopback Prism 5.14.2 port 4014-də 21 smoke testi keçdi, yalnız həmin owned proses ağacı bağlandı.
- Qeyd/növbəti sərhəd: T02 hələ tamam deyil; real health/API bazası be/api-base PR-də, real logout/token revocation T03-dədir. Prism DB yoxlaması və token ləğvini sübut etmir. Bu təsdiq əvvəlki T01 qeydinə aid yeni-söhbət tövsiyəsini əvəz edir.

## 2026-12-11 — T02 be/api-base → develop
- Nə edildi: Versioned API, vahid təhlükəsiz/localized error formatı, AZ/EN/RU middleware-i, explicit public-field resource/pagination helper-ləri və DB SELECT 1 ilə public health əlavə edildi; contract seriyası PR #14 ilə birləşdirilib.
- Necə yoxlandı: 95 backend test/2172 assertion, Pint 45 fayl; real PostgreSQL HTTP 200, AZ/EN/RU və 404/405; ayrıca owned PHP prosesində DB bağlantısı rədd ediləndə debug=true ilə təhlükəsiz HTTP 503; Composer strict validate və istisnasız installed/locked audit 0; Flutter analyze təmiz, 72 test keçdi.
- Qeyd/növbəti sərhəd: T02 statusu yekun API PR-si develop-a merge olduqda tamam sayılır; T03 bu eyni söhbətdə ayrıca task-dır. Real auth/logout/SMS/restaurant endpoint-ləri yoxdur, app hələ mock-dadır; migration/dependency/infra dəyişməyib, shared cache/queue və əsas DB dayandırılmayıb. Mövcud app testlərinin qeyri-fatal hit-test warning-ləri qalır; CI T04-dədir.


## 2026-12-12 — T03 [PR #16](https://github.com/IslamCabarli/Resto.az/pull/16), be/auth-otp → develop (Draft; not merged)
- Nə edildi: Hash-only/local-only OTP, atomik telefon/IP request kvotaları, Sanctum bearer auth, current-token logout, owner-only profil, yeni qoruyucu migration-lar və local demo admin əlavə edildi; T03 cihaz sərhədi açıq saxlanıldı.
- Necə yoxlandı: Müstəqil rerun 225 backend test/3587 assertion, Pint 70 fayl, Composer strict və istisnasız installed/locked audit 0; real PostgreSQL/Redis ilə 3 PHP serverində paralel verify yalnız 1 token, 5 səhv cəhd persist, request 204/204/204/429; main host OTP/me/logout/401 və oversized bearer 500→401/max-ID regression keçdi, owned fixture/server-lər təmizləndi.
- Qeyd/növbəti sərhəd: WHPX 80070005-dən sonra Murad cihaz QA-sını təxirə saldı; PR Draft qalır, merge və T03 checkbox yoxdur. App namizədi app/real-auth-dadır; real SMS/provider, restoran backend-i və CI yoxdur, shared cache/queue silinməyib; təfərrüat docs/verification/T03_AUTH.md.

## 2026-12-12 — T03 PR #16, fiziki Android acceptance davamı
- Nə edildi: Murad USB telefon QA-sını təsdiqlədi; əvvəlki deferral bu run üçün bitdi. Backend kodu dəyişmədi, mövcud Docker container/volume-ları no-build/no-pull ilə açıldı; native nəticələr və təhlükəsiz fixture cleanup sənədləşdirildi.
- Necə yoxlandı: Tam yeni exit-0 rerun 225 test/3587 assertion, Pint 70, strict validate və hər iki uncached audit təmiz, real stack probe PASS; Samsung Android 16-da eyni APK ilə real login, restart /me, logout/old-token 401, guest restart və invalid cleanup keçdi; normal APK bərpa olundu, yalnız owned 2 OTP/1 guest silindi, token 0.
- Qeyd/növbəti sərhəd: Native gate artıq PASS-dır; exact checked #16/#17 yalnız develop-a merge olunanda T03 tamamlanır, main dəyişmir. İlk uğursuz native run ayrıca qeyddədir; app fixture fokus regresiyası/103 test ayrıca app PR-dədir. Real SMS, iOS, restoran backend-i və CI yoxdur; shared cache/queue/telefon məlumatları silinməyib.

## 2026-12-12 — T03 [PR #17](https://github.com/IslamCabarli/Resto.az/pull/17), app/real-auth → develop (Draft; not merged)
- Nə edildi: Real main API auth və server-first logout, 401/safe-delete retry və serialized storage yarış qoruması; ayrıca token/cookie daşımayan public discovery client və explicit debug-only mock override əlavə edildi.
- Necə yoxlandı: Müstəqil rerun flutter analyze təmiz, 102 test (əvvəlki 72 saxlanıb); main/public URL, cari dil, logout 204/401/network/5xx/storage, paralel əməliyyatlar və raw-URL whitespace red→green regression yoxlandı; backend namizədinin real HTTP nəticəsi ayrıca qeyd olunur, Flutter cihaz sübutu kimi təqdim edilmir.
- Qeyd/növbəti sərhəd: Murad WHPX 80070005-dən sonra cihaz QA-sını təxirə salıb; native fixture hazırlanıb amma icra edilməyib. T03 checkbox açıqdır, Draft merge edilmir; be/auth-otp tələb olunur, discovery T07-yə qədər mock-dur, mövcud iki qeyri-fatal hit-test warning-i saxlanılıb.

## 2026-12-12 — T03 PR #17, fiziki USB Android acceptance davamı
- Nə edildi: İcazəli real telefon üçün yalnız debug/local fixture-də loopback host və eyni-host guard, təkrar OTP sahəsi üçün fokus reset/boolean input assertion və material_ui regresiya testi əlavə edildi; production auth kodu dəyişmədi, normal lib/main.dart sonda bərpa edildi.
- Necə yoxlandı: Analyze təmiz, 103 test; köhnə native unfocus/enterText problemi ayrıca reproduksiya olundu. İlk run A login-də FAILED kimi saxlanıldı; düzəldilmiş run B-də APK SHA 409b2c87 dəyişmədən PID 12782/13308/13579/13708 ilə dörd marker + All tests passed, real /me/logout/401 və native secure storage keçdi; aralarda reinstall/data-clear yox idi.
- Qeyd/növbəti sərhəd: Native acceptance PASS; exact checked #16/#17 develop merge-ləri formal T03 tamamlanmasıdır, main və T04 toxunulmur. Normal APK PID 14556 açıldı, owned backend fixture təmizləndi; real SMS, iOS, manual visual/physical keyboard, external-429/outage-device və CI sübutu deyil; discovery T07-yə qədər explicit mock qalır.

## 2026-12-12 — T03 yekun checked app PR #17 inteqrasiyası
- Nə edildi: Backend #16 artıq develop-a 6e98eaf7bbb1860f3d298e9be6e4927f5c41de37 ilə merge edilib; app branch həmin nəticəni daxil etdi və yeganə LOG konflikti hər iki PR-in ilkin/acceptance qeydləri itkisiz saxlanılaraq həll olundu.
- Necə yoxlandı: Birləşmiş ağacda backend cd1392d və app 68a2e84 tested source-ları byte-diff ilə eynidir; integrated flutter analyze exit 0 və 103 test PASS; tam backend exit-0 gate-ləri/actual phone dörd mərhələsi ayrıca evidence-dədir, docs-only yekun dəyişikliklər mənbəni dəyişmir.
- Qeyd/növbəti sərhəd: Bu final app PR #17-nin exact checked head-i develop-a merge ediləndə T03 checkbox qüvvəyə minir; bundan əvvəl Draft/native acceptance T03 tamamlanması kimi təqdim edilməyib. Main dəyişməz, yalnız merge/ancestry/tree təsdiqindən sonra T03 ref-ləri silinir; T04 başlamır, SMS/discovery/iOS/CI limitləri saxlanılır.

## 2026-12-12 — T04 infra/ci, PR #18 checked-merge təhvili
- Nə edildi: Develop-dan ayrıca infra/ci branch-də read-only/pinlənmiş backend və Flutter GitHub Actions quruldu; disposable PostgreSQL/PostGIS migration + DB-health smoke ayrıdır, mövcud backend/app source-ları və SQLite qoruyucuları dəyişməyib; müvəqqəti mənfi test yekun ağacdan silindi.
- Necə yoxlandı: Actual GitHub RED 48960312259 yalnız nəzərdə tutulan assertion-da 1 failed/225 passed verdi; actual GREEN 48960630904-də hər iki job PASS: backend 225 test/3587 assertion, Pint70, strict validate/iki uncached audit, real PG/PostGIS smoke; Flutter analyze/103 test. Probe silinəndən sonra lokal səkkiz gate exit0, env faylları dəyişməz; final docs head də ayrıca exact-head CI tələb edir, sübut docs/verification/T04_CI.md-dədir.
- Qeyd/növbəti sərhəd: T04 checkbox yalnız final checked PR #18 develop-a merge olanda qüvvəyə minir; merge SHA/final run PR metadata-sında saxlanılır, main dəyişmir, branch yalnız merge/ancestry/tree yoxlamasından sonra silinir. Admin/branch protection, production/SMS/native/iOS/deploy sübutu deyil; T05 ayrıca növbəti tapşırıqdır və burada başlanmır.

## 2026-12-12 — T05 contract/t05-restaurant-shapes
- Nə edildi: Muradın təsdiqi ilə Restaurant.cover_image_url nullable:true oldu və GET reviews üçün newest-first təsviri əlavə edildi; mock smoke metadata/shape yoxlamaları yeniləndi, highest-active-percent/no-stacking qərarı master-da qeyd edildi. Endpoint, field adı, qiymət formulu və auth dəyişmədi.
- Necə yoxlandı: Semantic müqayisə yalnız bu iki contract metadata fərqini təsdiqlədi; Redocly2.90.0 exit0/29 əvvəlki warning, owned loopback4014 Prism-də 21 HTTP + 2 metadata check PASS və server dayandırıldı. Lokal backend225/3587, Pint70, strict validate/iki audit/dev-stack; Flutter analyze/103 test — səkkiz gate exit0, env faylları dəyişməz. İlk 30s readiness cold dependency setup-a çatmadı; müşahidədən sonra 90s bounded retry uğurlu oldu.
- Qeyd/növbəti sərhəd: Bu yalnız T05 contract PR-dir; real restaurant/menu/QR endpoint testləri eyni T05 seriyasının ayrıca backend PR-dədir, T05 checkbox hələ yoxdur. Prism stateless-dir və review sıralaması/real endirim/DB sübutu deyil; primary4010/4011, main, host env/key/DB və telefon dəyişmir.

## 2026-12-12 — T05 contract/t05-qr-validation
- Nə edildi: Static review-dəki qeyri-bloklayıcı QR contract boşluğu ayrıca branch-də bağlandı: mövcud varchar/FormRequest limitinə uyğun token maxLength:255 və mövcud 422 ValidationError response sənədləşdirildi; mock metadata və iki negative request check əlavə olundu. Yeni endpoint/field/biznes qaydası yoxdur.
- Necə yoxlandı: Semantic diff yalnız bu iki metadata əlavəsidir; owned4014 Prism23 HTTP+4metadata PASS, server stopped; Redocly2.90.0 exit0/29 əvvəlki warning. Contract branch-də lokal backend225/3587/Pint70, strict validate/iki uncached audit/dev-stack və Flutter analyze/103 — səkkiz gate exit0, env dəyişməz; API branch nəticələri ilə qarışdırılmadı.
- Qeyd/növbəti sərhəd: Eyni T05 seriyasının backend PR20/head8769ebf-də ayrıca unknown255→404 və invalid256→422/object-errors contract regressiyaları var; faktiki backend431/7741 və owned realPG53HTTP+scope-microsecond proof ayrıca keçir. Bu contract merge-i T05 tamamlanması deyil; primary DB-yə T05 migration/seed hələ tətbiq edilməyib, final review/docs/CI/backend merge qalır.

## 2026-12-12 — T05 be/restaurants-menu, PR #20 checked-merge təhvili
- Nə edildi: Dörd additive migration/50 backend faylı ilə public detail/menu/QR, AZ/EN/RU fallback, safe IDs/whitelists, highest-only integer endirim, generated PostGIS location və collision-safe LOCAL demo5restoran/20kateqoriya/140item/30masa/5staff implement edildi; contract19/21 ayrıca merge olundu. Köhnə migrations/auth/dependencies/app discovery dəyişmədi.
- Necə yoxlandı: Lokal431/7741/Pint115/strictvalidate/ikiuncachedaudit/devstack +Flutteranalyze103 PASS; disposablePG53HTTP/geography/raw/ownedrollback/reapply/seedrepeat və primaryLOCAL4migration/ikiSeed/26readonlyHTTP PASS. Primarymövcud1admin/usercolumns/indexes/authrows/env/key qorundu,5staffəlavəolundu; pre-refresh25negativecase neverDBconnection. Static focusedreviews8769 P2ləri bağladı/noP1P2; runtimeleadindir, GitHubapproval deyil. İlk11fixturefailurevə initialprobe guardfailure ayrıca verification-da dürüst saxlanılır.
- Qeyd/növbəti sərhəd: Checkbox yalnız final exact-head-green PR20 develop-a checkedmerge ediləndə qüvvədədir; sonrun/merge metadataPR-dədir. Migrate:fresh/reset/globalflush/phone/realSMS/main/deploy yoxdur; yalnız owneddisposableDB/server/temp və merge/ancestry/tree sonrası taskref cleanup. MobilrestaurantdataT07-yədək mock; T06 hələ başlanmır.

## 2026-12-19 — T06 prerequisite be/t06-audit
- Nə edildi: T06-dan əvvəl hər iki audit 8 paketdə xəbərdarlıq tapdı. Guzzle 8.8.1 (tələb etdiyi PSR7 3.6.2), Predis 3.8.1 və altı Symfony komponenti 8.1.15-ə yeniləndi; yeni paket, ignore və composer.json dəyişikliyi yoxdur.
- Necə yoxlandı: Lock müqayisəsində yalnız 9 paket dəyişdi; backend tests, Pint, strict validate, hər iki uncached audit, dev-stack, Flutter analyze və test keçdi. Env dəyişmədi.
- Sərhəd: T06 axtarış contract və backend PR-ləri ayrıdır; bu yeniləmə T06-nı tamamlamır.

## 2026-12-19 — T06 contract/t06-search-validation
- Nə edildi: Mövcud GET /restaurants üçün seçimlərin sərhədləri, standart distance sıralaması, koordinat qaydaları və 422 əlavə olundu. Mövcud sahələr və cavablar saxlanıldı.
- Necə yoxlandı: Redocly 2.90.0 keçdi (28 xəbərdarlıq), ayrıca Prism 4014-də 24 HTTP və 5 metadata yoxlaması keçdi. #22 ilə eyni backend və Flutter mənbəyində 431/7741, Pint, strict validate, iki audit, dev-stack və analyze/103 keçdi.
- Sərhəd: Mock PostgreSQL filtrini sübut etmir; T06 backend testləri, real PostGIS və HTTP yoxlamaları be/search-budget üçündür. Mobil tətbiq dəyişməyib.

## 2026-12-19 — T06 be/search-budget
- Nə edildi: Aktiv restoranlar üçün public axtarış, dil fallback, büdcə/mətbəx/endirim filtrləri, PostGIS məsafə/radius, stabil səhifələmə; GiST, bigint büdcə, menyu triggerləri və restaurants:recalc-prices.
- Necə yoxlandı: 478 test/8371 assertion, Pint121, strict validate, iki audit, dev-stack, Flutter analyze/103; real PostGIS və 37 disposable + 34 primary HTTP yoxlaması keçdi. Ətraflı: docs/verification/T06_SEARCH_BUDGET.md.
- Sərhəd: #22 audit və #23 contract ayrıca birləşdi. Primary LOCAL-da yalnız yeni migration tətbiq edildi, mövcud sətirlər qorundu. T06 yalnız yoxlanmış develop merge-i ilə tamamlanır; mobil keçid T07-dir.

## 2026-12-19 — T07 be/t07-review-list
- Nə edildi: Mövcud public GET reviews aktiv restoran üzrə yalnız 5 açıq sahəni ən yeni tarix və ID sırası ilə qaytarır. Yeni cədvəl və indekslər, FormRequest və 404/422 testləri əlavə edildi.
- Necə yoxlandı: 486 test/8472 assertion, Pint125, strict validate, dev-stack, Flutter analyze/103 keçdi. Packagist timeout-dan sonra hər iki uncached audit keçdi. Disposable PG rollback/reapply + 12 HTTP və primary LOCAL yalnız yeni migration + 10 HTTP keçdi; köhnə sətirlər qorundu.
- Sərhəd: Primary rəylər boşdur; test rəyləri yalnız izolə olunmuş bazadadır. Order FK T08-də, yazma və served-order qaydaları T13-dədir. T07 mobil qəbul hələ ayrıdır.

## 2026-12-19 — T07 app/use-real-backend
- Nə edildi: Real API-ni standart işəsalma yolu kimi sənədləşdirdik, seçimlərə real mətbəx kodlarını və üç dildə demo adını əlavə etdik. #25 public review GET asılılığı birləşdi; debug mock yalnız explicit override ilədir.
- Necə yoxlandı: API36 Android emulatorunda real 5 restoran, AZ/EN/RU, boş axtarış, kombinə filtr→2, səhifə 1/2, detail, boş rəylər, Maps və Waze→Chrome handoff keçdi. Flutter analyze/106, backend486/8472, Pint125, strict validate, iki audit və dev-stack keçdi.
- Sərhəd: Chrome first-run göründü, native Waze və iOS təsdiqlənməyib. Normal main bərpa edildi. T07 yalnız checked develop merge ilə tamamlanır. Növbəti T08: orders və reviews.order_id FK.

## 2026-12-19 — T08 contract/t08-order-fields
- Nə edildi: OrderItem.note nullable cavab sahəsi, sifariş sorğularına 429 və tarixçənin səhifə xətasına 422 əlavə olundu. Köhnə sahələr saxlanıldı.
- Necə yoxlandı: Əlavələri çıxardıqda əvvəlki sxemlə eynidir. Redocly 2.90.0 keçdi (28 xəbərdarlıq), Prism 26 HTTP və 6 metadata yoxlaması keçdi. Backend və Flutter mənbəyi lokal yoxlanmış #26 ilə eynidir.
- Sərhəd: Mock real sifariş, məxfilik və qiymət sübutu deyil. Eyni seriyanın be/orders PR-i faktiki backend testlərini və DB sübutunu gətirir.

## 2026-12-19 — T08 be/orders
- Nə edildi: #27 contract, auth tələb edən sifariş yaratma, şəxsi tarixçə və detal, sabit məhsul qiyməti/adı, kuponun bir dəfə istifadəsi, 409 status qaydaları, reviews.order_id FK və limitlər.
- Necə yoxlandı: 649 test/9122 assertion, Pint138, strict validate, iki audit, dev-stack, Flutter analyze/106 keçdi; disposable PG 23 HTTP (iki gözləyən sessiya, bir kupon → 201/422), primary yalnız yeni migration və 4 HTTP. docs/verification/T08_ORDERS.md.
- Sərhəd: Primary müştəri məlumatı dəyişməyib. T08 yalnız checked develop merge ilə tamamlanır. T09 menyu/səbət, T12 checkout, T14 loyallıq, T15 ödənişdir.

## 2026-12-19 — T09 app/menu-cart
- Nə edildi: real menyu, kateqoriyalar və endirimli qiymətlər, restoran/masa üzrə Riverpod səbəti, miqdar və qeydlər; fərqli restoran üçün təsdiq, çıxışda təmizləmə.
- Necə yoxlandı: Flutter analyze/134, 320 px AZ/EN/RU 100% və 200%, real Android demo menyu/səbət; backend 649/9122, Pint138, strict validate, hər iki audit (şəbəkə timeout-dan sonra təkrar), dev-stack keçdi. apps/customer/verification/t09-menu-cart.md.
- Sərhəd: Yalnız checked develop merge ilə tamamlanır. Məbləğ ilkin hesablamadır. QR oxuma T10, sifarişin göndərilməsi T12, kupon qazanma T14.

## 2026-12-19 — T10 app/qr-scan
- Nə edildi: mobile_scanner 7.5.1, QR_HOST yoxlaması, icazə və xəta ekranları, public tables/resolve, masa konteksti, menyuya keçid, səbət təsdiqi, yalnız debug-da test kodu.
- Necə yoxlandı: Android API36 emulator kamerasında icazə rədd edildi, təkrar icazə verildi, real demo QR → Demo Nar Bağı masa 5 → menyu/səbət; Flutter analyze/168, backend 649/9122, Pint138, strict validate, iki audit, dev-stack keçdi. apps/customer/verification/t10-qr-scan.md.
- Sərhəd: Yalnız checked develop merge ilə tamamlanır. Fiziki telefon/iOS sınağı deyil. Çap üçün tables:qr-pdf T21-dədir. Növbəti T11 personal sifarişləridir.

## 2026-12-19 — contract/t11-staff-errors
- Nə edildi: personal sifarişlərinin GET/PATCH sorğuları üçün 422/429, PATCH üçün 401/404 sənədləşdirildi. Mövcud statuslar və uğurlu cavablar dəyişmədi.
- Yoxlama: əvvəlki müqavilə ilə semantik müqayisə, Redocly, Prism status filtri və səhv status sorğuları, PR CI.
- Sərhəd: Prism avtorizasiyanı yoxlamır. Restoran üzvlüyü, keçidlər və real DB sübutu be/staff-orders PR-indədir. T11 açıqdır.

## 2026-12-19 — T11 be/staff-orders
- Nə edildi: işçi hesabı, restoran təyinatı və üzvlük üzrə yoxlama, statusla süzülən siyahı, tranzaksiya daxilində status dəyişikliyi, ayrı limitlər və #31 müqaviləsinə uyğun xətalar.
- Necə yoxlandı: 705 test/9905 assertion, Pint142, strict validate, iki audit, dev-stack, Flutter analyze/168. İzolyasiya edilmiş PostgreSQL 34 HTTP: iki paralel qəbul 200/409, üzvlük ləğvində 403. LOCAL iki 401. docs/verification/T11_STAFF_ORDERS.md.
- Sərhəd: Yalnız checked develop merge ilə tamamlanır. Ödəniş provayderi və planşet tətbiqi ayrıca mərhələlərdir. T12 mobil sifariş təsdiqidir.

## 2026-12-19 — be/t12-coupons
- Nə edildi: T12 üçün mövcud GET /me/coupons müqaviləsi, şəxsi siyahı, yalnız dörd açıq sahə, istifadə və son tarix yoxlaması. Yeni sxem yoxdur.
- Necə yoxlandı: 707 test/9931 assertion, Pint143, strict validate, iki audit, dev-stack, Flutter analyze/168; disposable PostgreSQL 10 HTTP, primary auth 401.
- Sərhəd: T12 hələ açıqdır. Mobil checkout növbətidir; kupon qazanma və loyallıq T14-də qalır.

## 2026-12-19 — T12 app/checkout-order
- Nə edildi: Səbətdən girişə və geri keçid, şəxsi kuponlar, sifariş yaratma, server məbləğləri və 5 saniyəlik status yoxlaması.
- Necə yoxlandı: Flutter analyze/197, backend 707/9931, Pint143, strict validate, iki audit və dev-stack. Android + ayrıca PostgreSQL: 2502 − 500 = 2002 qəpik, tarixçə və status. apps/customer/verification/t12-checkout.md.
- Sərhəd: Yalnız yoxlanmış develop merge ilə tamamlanır. Sifariş yaradılıb, ödənilməyib. Rəylər və profil T13, loyallıq T14.

## 2026-12-19 — T13 be/reviews
- Nə edildi: Aktiv restoranda yalnız öz served sifarişinə bir rəy, 1–5 bal, eyni tranzaksiyada orta bal və say yenilənməsi.
- Necə yoxlandı: 738 test/10263 assertion, Pint146, strict validate, iki audit, dev-stack, Flutter analyze/197. Ayrı PostgreSQL-də 32 HTTP, paralel 201/422 və 201/201, əsas LOCAL 401. docs/verification/T13_REVIEWS.md.
- Sərhəd: Mövcud POST və GET müqaviləsi, miqrasiya yoxdur. T13 profil, tarixçə və mobil rəy yoxlamasından sonra tamamlanır.

## 2026-12-19 — T13 app/reviews-profile
- Nə edildi: Profil adı və dili, şəxsi sifariş tarixçəsi, served sifarişə rəy, restoran məlumatlarının yenilənməsi və kupon sayğacı üçün API bağlantısı.
- Necə yoxlandı: Flutter analyze/211, backend 738/10263, Pint146, strict validate, iki audit və dev-stack. Android-də profil → tarixçə → 5 ballıq rəy → restoran səhifəsi. apps/customer/verification/t13-reviews-profile.md.
- Sərhəd: Yoxlanmış develop merge ilə tamamlanır. Sifariş test bazasında served idi; ödəniş yoxlanılmayıb. Sayğacın real backend hissəsi T14-dədir.

## 2026-12-19 — T14 be/coupons-loyalty
- Nə edildi: GET /me/loyalty, 3000 qəpik həddi, 10 ödənişə 90 günlük 500 qəpiklik kupon, təkrarsız sayğac, ləğv və geri ödəniş. Kupon tətbiqi T08-dəki kimi qalır.
- Necə yoxlandı: 751 test/10411 assertion, Pint150, strict validate, iki audit, dev-stack, Flutter analyze/211. PostgreSQL 20 HTTP və üç paralel sınaq, LOCAL bir miqrasiya/3 HTTP. docs/verification/T14_LOYALTY.md.
- Sərhəd: Yalnız yoxlanmış develop merge ilə tamamlanır. T15 paid/refunded statuslarını saxladıqdan sonra eyni tranzaksiyada Loyalty::synchronize çağırmalıdır. Real ödəniş yoxdur.

## 2026-12-19 — contract/t15-payment-sandbox
- Nə edildi: Ödəniş üçün 422/429/503, imzalı bildiriş və yalnız local/staging mühiti üçün test əməliyyatı. Mövcud metodlar və UUID açarı saxlanıldı.
- Necə yoxlandı: Əvvəlki müqavilə dəyişməyib, Redocly 2.90.0 keçdi (28 xəbərdarlıq), Prism 34 HTTP + 8 metadata. Dəyişməyən kod: backend 751/10411, Pint150, strict validate, iki audit, dev-stack, Flutter analyze/211.
- Sərhəd: 202 yalnız qəbul deməkdir. İmza, növbə və təkrar yoxlamaları T15 backend PR-da olacaq; mock ödəniş sübutu deyil.

## 2026-12-19 — T15 be/payments-sandbox
- Nə edildi: Test sessiyası, UUID açarı, imzalı bildiriş, şifrələnmiş növbə işi, ödəniş və geri ödənişlə loyallıq və hesablaşma qeydləri. Simulyasiya yalnız local/staging mühitlərindədir.
- Necə yoxlandı: 771 test/10658 assertion, Pint163, strict validate, iki audit, dev-stack, Flutter analyze/211. PostgreSQL 29 HTTP, Redis 5 iş, üç paralel sınaq. LOCAL yalnız bir miqrasiya və 4 HTTP yoxlaması. docs/verification/T15_PAYMENTS.md.
- Sərhəd: Yoxlanmış develop merge ilə tamamlanır. Bank, canlı pul və cüzdan inteqrasiyası yoxdur. T16 mobil simulyasiya, T17 yayım, T20 hesabatdır.

## 2026-12-19 — T16 app/payments
- Nə edildi: Sifarişdən ödənişə keçid, mobil cüzdanın qeyri-aktiv düyməsi, debug simulyasiyası, etibarlı təkrar cəhd və server təsdiqinin izlənməsi.
- Necə yoxlandı: Android API36, PostgreSQL, Redis — itmiş cavabdan sonra eyni açar, sürətli toxunuşlarda bir ödəniş, 2002 qəpik. Flutter analyze/229, backend 771/10658, Pint163, validate, iki audit və dev-stack. apps/customer/verification/t16-sandbox-payments.md.
- Sərhəd: Yoxlanmış develop merge ilə tamamlanır. Real cüzdan, bank və iOS sınağı yoxdur. Növbəti T17 mətbəx kanalıdır.

## 2026-12-19 — T17 contract/t17-broadcast-auth
- Nə edildi: Mətbəxin özəl kanalı üçün kök POST /broadcasting/auth, bearer, socket_id, channel_name və birbaşa auth cavabı. Mövcud /api/v1 əməliyyatları dəyişməyib.
- Necə yoxlandı: Əvvəlki müqavilə semantik olaraq saxlanıb. Redocly 2.90.0 keçdi (28 xəbərdarlıq), Prism və ayrıca lokal keçid ilə 36 HTTP + 9 metadata. Backend 771/10658, Pint163, validate, iki audit, stack, Flutter analyze/229.
- Sərhəd: Mock yalnız formatı yoxlayır. T17 hələ açıqdır; Reverb, əməli icazə və hadisələr be/realtime-kitchen PR-ında yoxlanacaq.

## 2026-12-19 — T17 be/realtime-kitchen
- Nə edildi: Reverb, özəl restoran kanalı, əməkdaş icazəsi, tranzaksiyadan sonra şifrəli növbə, ödəniş və status hadisələri. PHP imicinə pcntl əlavə edildi.
- Necə yoxlandı: İki PostgreSQL/Redis/Reverb sınağı, hərəsində 15 HTTP, iki restoran, icazəsiz abunə rədd edildi. Backend 784/10852, Pint172, validate, auditlər və stack, Flutter analyze/229. docs/verification/T17_REALTIME.md.
- Sərhəd: Yoxlanmış develop merge ilə tamamlanır. Mövcud açıq bağlantının dərhal ləğvi, istehsal mühiti və T19 planşet gecikməsi təsdiqlənməyib.

## 2026-12-19 — T18 app/shared-core
- Nə edildi: API, OTP və sessiya, ortaq modellər, yaddaş, dil seçimi, mövzu və formatMoney packages/resto_core paketinə köçürüldü. Müştəri tətbiqi yerli paketi işlədir.
- Necə yoxlandı: Hər iki Flutter analizindən və 229 + 4 testdən keçdi. Android-də əvvəlki test ödənişi yenidən yoxlandı. Backend 784/10852, Pint172, validate, iki audit və stack. apps/customer/verification/t18-shared-core.md.
- Sərhəd: Yoxlanmış develop merge ilə tamamlanır. Xarici paket versiyaları dəyişməyib. Mətbəx tətbiqi və planşet sınağı T19-dadır.

## 2026-12-19 — T19 app/kitchen-orders
- Nə edildi: Personal üçün OTP, üç sütunlu mətbəx paneli, Reverb, 5 saniyəlik yeniləmə, bildiriş və statuslar. Flutter CI artıq hər iki tətbiqi və ortaq paketi yoxlayır.
- Necə yoxlandı: İki Android emulyatorunda 925–1178 ms, mətbəxdən qəbul və müştəridə status. Flutter 18 + 229 + 4 test; backend 784/10852, Pint172, validate, iki audit, stack. apps/restaurant/verification/t19-kitchen.md.
- Sərhəd: Yalnız LOCAL test ödənişi; fiziki səs və iOS yoxlanmayıb. Növbəti iş T20 hesabatıdır.

## 2026-12-19 — T20 be/payouts-split
- Nə edildi: payouts:summary restoran üzrə Bakı tarixləri ilə ilkin ödənişləri, geri ödənişləri, komissiyanı, kuponu və xalis məbləği qəpiklə göstərir.
- Necə yoxlandı: 787 test / 10924 təsdiq, Pint174, validate, iki audit, stack; Flutter 229 + 18 + 4. Ayrı PostgreSQL bazasında 29 HTTP, 5 iş, 11 CLI sınağı. docs/verification/T20_PAYOUTS.md.
- Sərhəd: Yalnız oxunan hesabatdır; real pul köçürmür. T21 restoranın əlavə edilməsi və çap üçün masa QR-larıdır.

## 2026-12-19 — T21 be/admin-tools
- Nə edildi: JSON yoxlaması, restoranın menyu və masalarla bir əməliyyatda yaradılması, məxfi A4 QR kartları. Filament üçün yerli ext-intl çatışmadığından plandakı CLI alternativi seçildi.
- Necə yoxlandı: Hazır fayldan PDF-ə 22 saniyə, 7/7 masa, 11 HTTP. Backend 798/11119, Pint181, validate, iki audit, stack; Flutter 229 + 18 + 4. docs/verification/T21_ADMIN.md.
- Sərhəd: Fiziki çap və restoranın yerində yoxlanması ayrıca qalır. T22 staging üçün server, domen və giriş icazəsi lazımdır.

## 2026-12-19 — T22 infra/staging (hazırlıq)
- Nə edildi: İki PHP-FPM, nginx TLS, PostGIS, Redis, Reverb, worker, monitorinq, ehtiyat nüsxə və server təlimatı. infra/README.md.
- Necə yoxlandı: Ayrı lokal mühitdə 6 HTTPS cavabı, hər iki replika, WSS, ortaq keş, baza bərpası və RDB. Backend 798/11119, Pint181, validate, iki audit, stack; Flutter 229 + 18 + 4.
- Sərhəd: T22 açıqdır. Server, DNS, sertifikat, Sentry, icazəli yerləşdirmə və xarici health yoxlaması gözlənilir. Real məlumat və canlı ödəniş istifadə edilməyib.

## 2026-12-19 — T22 infra/staging-ipv4
- Nə edildi: Domen almadan sabit IPv4 ilə HTTPS və WSS, daxili Reverb bağlantısı, sertifikat yoxlaması və nginx reload-tls əmri. infra/README.md.
- Necə yoxlandı: Lokal IP və DNS mühitlərində 12 HTTPS cavabı, hər iki replika, WSS, Reverb, yanlış IP-nin rəddi və yeni sertifikat. Backend 800/11136, Pint182, validate, iki audit, stack; Flutter 229 + 18 + 4.
- Sərhəd: T22 açıqdır. VPS, real TLS və avtomatik yenilənmə, Sentry, icazəli yerləşdirmə və xarici health yoxlaması gözlənilir.

## 2026-12-19 — T23 be/hardening
- Nə edildi: Menyu sorğuları optimallaşdırıldı, siyahı/menyu 4/6 sorğu ilə yoxlandı, sifariş oxuma limiti və ayrıca lokal k6 sınağı əlavə edildi. docs/load-test.md.
- Necə yoxlandı: 200 VU, 1800 sorğu, 600 sifariş, 0 xəta; HTTP p95 921,32 ms, tam axın p95 2622,05 ms. PostgreSQL indeksləri və yekunlar, 801/11273, Pint182, validate, iki təmiz audit, stack; Flutter 229 + 18 + 4.
- Sərhəd: Murad lokal T23-ə keçidi təsdiqlədi. T22 real serverə yerləşdirmə hələ açıqdır. Nəticə VPS tutumu, canlı ödəniş və ya buraxılış təsdiqi deyil.

## 2026-12-19 — T24 app/release-prep (lokal hazırlıq)
- Nə edildi: Resto adı, ikon, açılış ekranı, xarici Android imzalama konfiqurasiyası, üç dildə mağaza və məxfilik layihələri, 9 ekran şəkli. docs/release/README.md.
- Necə yoxlandı: API 36 emulyatorunda debug APK, açılış ekranı, AZ/EN/RU siyahı, menyu və səbət; açarsız release bloklandı. Flutter 229 + 18 + 4; backend 801/11273, Pint182, validate, iki audit, stack.
- Sərhəd: T22 və T24 açıqdır. VPS, təsdiqli imzalama və iki ehtiyat nüsxə, HTTPS APK/AAB, cihaz və hüquqi baxış gözlənilir. iOS statik yoxlanılıb, heç nə yayımlanmayıb.

## 2026-12-25 — P01 prerequisite · chore/prelaunch-audit
- Nə edildi: Yalnız Composer lock: league/commonmark 2.10.10 → 2.11.1 və predis/predis 3.8.1 → 3.8.2. Üç xəbərdarlığa görə P01-dən əvvəl ayrıca düzəliş.
- Necə yoxlandı: Backend 801/11273, Pint 182, strict validate, iki keşsiz audit təmiz; PostgreSQL/PostGIS və Redis cache/queue, Flutter analyze və 229+18+4 test keçdi.
- Sərhəd: Audit istisnası əlavə edilmədi. API, tətbiq, sxem və şəxsi mühit faylları dəyişmədi; P09-un tam təhlükəsizlik baxışı deyil.

## 2026-12-25 — P01 prelaunch/config
- Nə edildi: Backend və Flutter ünvanları env/define-dan; production boot və config:check, yalnız açıq CORS siyahısı, mobil bearer rejimi, şərhli şablon və build təlimatı.
- Necə yoxlandı: Backend 827/11328, Pint 185, validate və hər iki audit, stack, Flutter analyze və 230+18+4 test; production sınaq ayarları keçdi, boş QR_HOST startı blokladı, health 200 və dörd CORS yoxlaması.
- Sərhəd: Tətbiq mənbələrində sabit lokal host yoxdur; Docker-in təhlükəsiz loopback bind/probe və daxili DNS ünvanları, CI və mock alətləri ayrıca infrastruktur elementləridir. Real server və imzalı build yoxlanılmadı.

## 2026-12-25 — P02 contract/p02-payments
- Nə edildi: Yalnız ödəniş webhook-u üçün mövcud NotFound (404) cavabı əlavə edildi. Üç ödəniş əməliyyatının 404 metadatası yoxlanır.
- Necə yoxlandı: Əlavə silindikdə əvvəlki sxemlə eynidir. Prism 36 HTTP + 9 metadata, Redocly 28 xəbərdarlıq, backend 827/11328, Pint 185, validate və auditlər, stack, Flutter 230+18+4.
- Sərhəd: Bu PR davranışı dəyişmir. Production-da fake sürücünün 404 qaytarması P02 backend testləri ilə ayrıca yoxlanılacaq.

## 2026-12-25 — P02 be/payment-boundary
- Nə edildi: PAYMENT_DRIVER=fake|none, WebhookVerifier, status sorğusu, production üçün 404 sərhədi, məxfi məlumat daşımayan xəta və provayder təlimatı.
- Necə yoxlandı: 831 test/11389 assertion, Pint 187, validate və iki audit, stack, Flutter 230+18+4. Production kernel 404×3; ayrıca PostgreSQL/Redis: 29 HTTP, üç paralel sınaq, 5 iş, bir uğursuz işin dəqiq UUID ilə uğurlu təkrarı.
- Sərhəd: Yalnız sandbox. İlk 401 middleware sırası ilə düzəldildi. Canlı müqavilə, adapter, müstəqil təhlükəsizlik və maliyyə baxışı gözlənilir. Real ödəniş və geri köçürmə olmayıb.

## 2026-12-25 — P03 app/wallet-boundary
- Nə edildi: Ödəniş görünüşü PaymentMethodSheet-ə ayrıldı. WALLET_PAY_ENABLED standart olaraq bağlıdır; Android manifesti və iOS entitlement şablonu üçün açıq merchant ID ayarları sənədləşdirildi.
- Necə yoxlandı: Backend 831 test/11389 assertion, Pint 187, validate, iki audit və stack; Flutter analyze, 231+18+4 test. Bayraq açıq 19 ödəniş testi; Gradle birləşmiş manifestində 4 rejim, iOS plist statik yoxlandı.
- Sərhəd: Cüzdan görünüşü əməliyyat aparmır, yalnız server ödənişi təsdiqləyir. Real hesablar və imzalama gözləyir. Windows-da iOS build və cihaz sınağı aparılmadı.

## 2026-12-25 — P04 be/sms-providers
- Nə edildi: SmsProvider, none və yalnız local/staging-də məxfi məlumat yazmayan log sürücüsü, adapter seçimi, AZ/EN/RU şablonları və provayder təlimatı.
- Necə yoxlandı: 846 test/11500 assertion, Pint 189, validate, iki audit, stack və Flutter 231+18+4. İzolə PostgreSQL/Redis-də 19 HTTP-kernel sorğusu: production log/none 503, limit, müddət, təkrar istifadə və staging sabit kod rəddi.
- Sərhəd: Real SMS və sender ID gözləyir. Production sınağında uğurlu göndəriş əvəzinə müvəqqəti yaddaş adapteri istifadə edildi. Staging Compose none rejimindədir.

## 2026-12-25 — P05 contract/account-deletion
- Nə edildi: Yalnız cari müştəri üçün bearer DELETE /me, boş 204, xəta halları və mock yoxlamaları əlavə edildi.
- Necə yoxlandı: Əvvəlki müqavilə strukturca dəyişməyib; Prism 37 HTTP + 10 metadata, Redocly etibarlı (28 xəbərdarlıq). Backend 846/11500, Pint 189, validate, iki audit, stack və Flutter 231+18+4.
- Sərhəd: Müqavilə mərhələsidir; həqiqi hesab silinməyib. Tokenlərin ləğvi, saxlanma və təkrar qeydiyyat P05 tətbiq PR-ında sınaqdan keçirilməlidir.

## 2026-12-25 — P05 feature/account-deletion
- Nə edildi: Müştəri profilindən üçdilli təsdiqlə hesab silmə, şəxsi sahələrin təmizlənməsi, bütün tokenlərin ləğvi, maliyyə uçotunun saxlanması və /privacy, /terms layihələri.
- Necə yoxlandı: Backend 851 test/11593 assertion, Pint 191, validate, iki audit, stack və Flutter 242+18+4. Ayrı PG/Redis-də 25 HTTP sorğusu: iki token 401, eyni nömrə ilə yeni hesab və boş tarixçə, logout 401, ödəniş və komissiya saxlanıldı. AZ/EN/RU 320px/200% testləri keçdi.
- Sərhəd: Yalnız müştəri hesabı. Ödəniş və xidmət yekunlaşmadan silinmir. Vəkil təsdiqi, əlaqə, saxlanma, ehtiyat nüsxələr və xarici müraciət kanalı gözləyir; hüquqi mətnlər ictimai yayımlanmayıb.

## 2026-12-25 — P06 feature/table-links
- Nə edildi: QR_HOST üzrə üçdilli /t/ keçidi, mağaza ünvanları, Android və iOS assosiasiya sənədləri, eyni skan mexanizmi ilə açılan keçidlər və kartların yenidən çap təlimatı.
- Necə yoxlandı: Backend 856 test/11691 assertion, Pint 193, validate, iki audit, stack; Flutter 244+18+4, Nginx sintaksisi, iOS plist. API 36 emulyatorunda ayrı PG/Redis ilə HTTPS VIEW ilk açılışda masa 5, açıq tətbiqdə masa 6; yad host rədd edildi. PDF ixracı yoxlanıldı.
- Sərhəd: Keçid emulyatorda paketə yönəldilib. İctimai domen, cihazın avtomatik domen təsdiqi, mağaza və sertifikat dəyərləri, iOS build və fiziki çap gözləyir.

## 2026-12-25 — P07 infra/deploy-rehearsal
- Nə edildi: Deploy üçün ortaq skript, tətbiq keşləri, worker/Reverb yenilənməsi, uyğun əvvəlki image-ə qayıdış, IPv4/domen seçimi, gündəlik nüsxə, 14 günlük saxlama, təcrid olunmuş bərpa və GO_LIVE təlimatı.
- Necə yoxlandı: Təmiz lokal Docker: 8 xidmət, 16 miqrasiya, HTTPS, sınaq restoranı və 7 masalı PDF, worker/Reverb yeniləndi. PostgreSQL bərpasında 7 masa və iki sınaq sətri (3500 qəpik) yoxlandı, zədələnmiş nüsxə rədd edildi. Backend 856/11691, Pint 193, validate, iki audit, stack; Flutter 244+18+4.
- Sərhəd: İctimai VPS, sertifikat verilməsi, server cron-u, uzaq ehtiyat nüsxəsi və əvvəlki versiyaya real keçid yoxlanmayıb. Redis arxivi yoxlanılıb, növbə təkrar icra edilməyib.

## 2026-12-25 — P08 contract/smoke-environment
- Nə edildi: GET /health üçün yalnız local/staging sınaq rejimini göstərən ixtiyari X-Resto-Sandbox başlığı müqaviləyə əlavə edildi.
- Necə yoxlandı: Əlavəni çıxaranda əvvəlki müqavilə tam eynidir. Prism 37 HTTP + 11 metadata, Redocly valid (28 xəbərdarlıq), backend 856/11691, Pint 193, validate, iki audit, stack, Flutter 244+18+4.
- Sərhəd: Başlıq autentifikasiya deyil. Production-da qaytarılmır; icra və real yoxlama ayrıca P08 PR-ındadır.

## 2026-12-25 — P08 tools/smoke-checks
- Nə edildi: Node smoke skripti production-da yalnız 3 açıq GET göndərir; local/staging üçün təsdiqlənmiş host və server siqnalı tələb edir. QR, OTP, sifariş, sandbox ödənişi, status və mətbəxin özəl kanalını yoxlayır.
- Necə yoxlandı: Backend 862/11715, Pint 193, validate, iki audit, stack; Flutter 244+18+4, Node 26 test. Ayrı PG/Redis və HTTPS/WSS ilə 5 ssenari: 2 ödənmiş sifariş, 2 payout, 0 qalıq müştəri tokeni; production-a yazı və söndürülmüş SMS rədd edildi.
- Sərhəd: Staging sınağında birdəfəlik kodu təcrid edilmiş test adapteri ötürüb. Real SMS, bank, ictimai server və fiziki mətbəx sınağı deyil.

## 2026-12-25 — P09 contract/route-limits
- Nə edildi: Əvvəlki 11 limit cavabını saxlayaraq 13 əməliyyata 429 və ortaq RateLimited cavabı əlavə edildi.
- Necə yoxlandı: Əlavələr çıxarılanda əvvəlki müqavilə dəyişməyib. Prism 37 HTTP + 12 metadata, Redocly valid (26 xəbərdarlıq); backend 862/11715, Pint 193, validate, iki audit, stack, Flutter 244+18+4.
- Sərhəd: Bu PR yalnız müqavilə və mock yoxlamasıdır; faktiki limitlər və icazə sınaqları P09 icrasındadır.

## 2026-12-25 — P09 security/route-budgets
- Nə edildi: API-də autentifikasiyadan əvvəl marşrut və IP üzrə limitlər, etibarsız proxy başlıqlarının rəddi, şəxsi disk üçün HTTP marşrutlarının bağlanması, rol və açar rotasiyası siyahısı.
- Necə yoxlandı: Backend 867/12152, Pint 195, validate, iki audit, stack; Flutter 244+18+4, Node 26. Keşli production sınağı: PostgreSQL/Redis, 158 HTTP, iki 429. Git-də 206 commit və 1241 blob, üç pub outdated nəticəsi yoxlanıldı.
- Sərhəd: Dart 3.14.0 pub audit əmrini tanımır (64); outdated xəbərdarlıq sahələri ayrıca yoxlanılıb. Real açarlar dəyişdirilməyib, xarici infrastruktur və müstəqil audit açıqdır.

## 2026-12-25 — P10 contract/dependency-health
- Nə edildi: GET /health 503 təsviri Redis və növbəyə genişləndi, ixtiyari Retry-After əlavə edildi.
- Necə yoxlandı: Əvvəlki müqavilənin qalan hissəsi eynidir. Prism 37 HTTP + 13 metadata, Redocly valid (26 xəbərdarlıq), backend 867/12152, Pint 195, validate, iki audit, stack, Flutter 244+18+4.
- Sərhəd: Komponent adları və diaqnostika cavabda açıqlanmır. Bu PR yalnız müqavilədir; icra və real nasazlıq sınağı ayrıca aparılır.

## 2026-12-26 — P10 feature/safe-monitoring
- Nə edildi: Boş DSN-də sönən Sentry bildirişləri, hər iki mobil tətbiq üçün yalnız sabit xəta kateqoriyaları, backend və özəl staging ötürücüsü, DB/Redis/növbə və worker yoxlaması, monitorinq təlimatı.
- Necə yoxlandı: Backend 873/12227, Pint 198, validate, iki audit, stack; Flutter 244+18+9, Node 26. Ayrı PG/Redis-də worker olmadan 503, işləyəndə 200; DB, Redis və növbə nasazlıqlarında 503. Təmiz 8 xidmətli məşqdə HTTPS, ötürücü və bərpa keçdi.
- Sərhəd: Sentry qəbul xidməti, ictimai uptime və mobil cihazda xəta çatdırılması real hesabla sınanmayıb. Xəta mətni və şəxsi məlumat ötürülmür.

## 2026-12-26 — P11 feature/pilot-operations
- Nə edildi: Bakı tarixləri ilə CSV, yalnız sınaq üçün menecer/sahib təsdiqli tam geri ödəniş və tranzaksiyalı jurnal, bir əmrlə yerli demo və QR PDF, mətbəxdə bağlantı göstəricisi və avtomatik bərpa.
- Necə yoxlandı: Backend 878/12319, Pint 201, validate, iki audit, stack; Flutter 244+21+9, Node 26. Ayrı PostgreSQL-də 17 miqrasiya, iki paralel qaytarışdan biri uğurlu, bir əks yazı, xalis sıfır, Bakı sərhədi, iki demo icrası və altı QR kodun PDF-dən müstəqil oxunması.
- Sərhəd: Yeni miqrasiya əsas bazaya tətbiq edilməyib. Bank əməliyyatı yoxdur. Operator girişi və təsdiq ayrıca yoxlanmalıdır; fiziki planşetdə səs və ekranın oyaq qalması, çap və real pilot açıqdır.

## 2026-12-26 — P12 app/release-checks
- Nə edildi: Android release üçün R8, resurs optimallaşdırması və qayda fayllarını yoxlayan Gradle tapşırığı, versiya və iOS statik yoxlamaları, mağaza və imzalı qəbul təlimatı.
- Necə yoxlandı: Backend 878/12319, Pint 201, validate, iki audit, stack; Flutter 244+21+9, Node 26, Python 2. Offline Gradle qaydası keçdi; optimallaşdırma sönəndə və imza ayarı olmayanda gözlənilən imtina. APK/AAB qrafında R8, iOS-da 19 ikon mövqeyi, 6 icazə mətni, 9 mağaza şəkli yoxlandı.
- Sərhəd: P12/T24 imzalı qəbul açıqdır: açar, real build və R8 nəticəsi, mağaza versiya tarixçəsi, staging, release emulyator/cihaz və iOS build sınanmayıb.

## 2026-12-26 — P13 contract/customer-push
- Nə edildi: Cari müştəri sessiyası üçün POST/DELETE /me/push-token müqaviləsi; token yalnız yazılır, cavab 204 və boşdur.
- Necə yoxlandı: Əvvəlki sxem strukturca dəyişməyib. Prism 40 HTTP + 14 metadata, Redocly valid (26 xəbərdarlıq), backend 878/12319, Pint 201, validate, iki audit, stack, Flutter 244+21+9.
- Sərhəd: Yalnız müqavilə və sintetik mock testləri. Backend, bildiriş və FCM çatdırılması bu PR-da yoxdur.

## 2026-12-26 — P13 be/customer-push
- Nə edildi: Sessiyaya bağlı şifrəli cihaz qeydiyyatı və silinməsi, status dəyişikliyindən sonra sabit log siqnalı; PUSH_DRIVER standart olaraq sönülüdür.
- Necə yoxlandı: Backend 884/12456, Pint 208, validate, iki audit, stack; Flutter 244+21+9, Node 26. Ayrı PG/Redis: 18 miqrasiya, 35 HTTP, 5 siqnal, logda 8 həssas dəyər aşkarlanmadı, çıxış/silinmədən sonra 0 qeyd.
- Sərhəd: Yalnız inteqrasiya yeri: real FCM, mobil icazələr və cihazda çatdırılma yoxdur. Əsas bazaya miqrasiya tətbiq edilməyib. Polling və Reverb qüvvədədir.

## 2026-12-26 — P14 qa/prelaunch-handoff
- Nə edildi: [Yekun sübutlar](../verification/P14_PRELAUNCH.md), [açıq risklər](OPEN_ISSUES.md) və [T23 təkrarı](../load-test.md). P05-in anonim hesab yoxlaması ilə uyğun olmayan köhnə yük testi istifadəçiləri yalnız təcrid olunmuş sınaqda düzəldildi.
- Necə yoxlandı: Backend 884/12456, Pint 208 + fixture, validate, iki təzə audit, stack; Flutter 244+21+9, Node 26, Python 2, Prism 40+14. İki k6 sınağının hər birində 200 VU, 600 axın, 1800 sorğu, 0 xəta; son HTTP p95 1094,61 ms. 8 xidmət, 18 miqrasiya, HTTPS, bərpa və ayrıca 5 HTTPS/WSS smoke ssenarisi keçdi.
- Sərhəd: Yalnız yerli hazırlıq. T22, T24/P12 imzalı qəbul, real pul, SMS, FCM, iOS, fiziki QR/planşet, hüquq və müstəqil təhlükəsizlik baxışı açıqdır. Dart pub audit əmri yoxdur. Əsas baza, main, imza və dərc dəyişməyib.

## 2026-12-26 — P15 contract/menu-management
- Nə edildi: İşçi menyusunun oxunması, məhsul yaratma, qismən dəyişmə və arxivləmə müqaviləsi. Mövcud qəpik/endirim sahələri, üç rol və If-Match ilə versiya yoxlaması.
- Necə yoxlandı: Əvvəlki OpenAPI strukturunun eyniliyi, Prism 53 HTTP + 15 metadata, Redocly keçdi (26 xəbərdarlıq). Backend 884/12456, Pint 208, validate, iki audit və stack; Flutter 244+21+9, Node 26, Python 2.
- Sərhəd: Statik müqavilə və mock nümunələridir. Rol, audit və yarış davranışının real yoxlaması P16-da, tətbiq P17-dədir.

## 2026-12-26 — P16 prerequisite chore/carbon-audit
- Nə edildi: #73 üçün CI-də yeni çıxan GHSA-5cvh-686p-h46c və GHSA-3hfg-7jjg-93f8 xəbərdarlıqlarını aradan qaldırmaq üçün yalnız nesbot/carbon 3.15.2 → 3.17.0 kilid yeniləməsi.
- Necə yoxlandı: CI 51944051059 və keşsiz lokal audit eyni iki problemi təsdiqlədi. Packagist, dry-run, təzə installed/locked auditlər, strict validate, stack, backend 884/12456, Pint 208, Flutter 244+21+9, Node 26 və Python 2 keçdi.
- Sərhəd: İstisna və ya yoxlama azaldılması yoxdur. Menyu tətbiqi #73-də ayrıca yoxlanır.

## 2026-12-26 — P16 be/menu-management
- Nə edildi: İşçi menyusu, rol və restoran üzrə nəzarət, versiyalı redaktə, arxiv, audit və qurtarmış məhsul üçün üçdilli 422. Arxiv müştəri axtarışından və endirim nişanından da çıxır.
- Necə yoxlandı: [P16 sübutları](../verification/P16_MENU.md): backend 922/12948, Pint 216, validate, iki audit, stack, Flutter 244+21+9, Node 26, Python 2. Ayrı PG/Redis 64 HTTP, iki paralel yazı 200/412; 19 miqrasiya ilə bərpa, 5 smoke ssenarisi və 1800 sorğuda 0 yük xətası.
- Sərhəd: Əsas baza dəyişməyib. Köhnə sxemə yeni kod qoşulmasın. Mobil redaktə və səbət sınağı P17-dədir.

## 2026-12-26 — P17: let restaurant staff manage the menu and guard unavailable checkout
- Nə edildi: Restoran menyusu: kateqoriyalar, Var/Qurtarıb, rəhbər üçün yaratma, qiymət/endirim, tərcümələr və təsdiqli arxiv; müştərinin 422 cavabında səbəti saxlanır.
- Necə yoxlandı: İki Android API 36 emulyatoru: sifariş → qurtarıb → rədd → qiymət → yeni sifariş; SQL 451/1703 qəpik, 3 audit. Flutter 245+34+9, backend 922, Node 26, Python 2.
- Sərhəd: Yalnız lokal, təcrid olunmuş debug sınağı; menyu yeniləmə ilə dəyişir. Real cihaz, SMS və ödəniş yoxlanmadı.

## 2026-12-26 — P18 contract: protect order retries and allow unpaid cancellation
- Nə edildi: POST /orders üçün seçimli Idempotency-Key, sahibin ödənilməmiş sifarişi üçün POST /orders/{orderId}/cancel, yeni 409 halları və Prism yoxlaması.
- Necə yoxlandı: Köhnə müqavilə müqayisəsi, Prism 54 HTTP + 16 metadata, Redocly keçdi (26 xəbərdarlıq); 922 backend, 245+34+9 Flutter, Node 26, Python 2.
- Sərhəd: Hələ yalnız müqavilədir. Ləğv pul və ya kupon qaytarmır; ödəniş gözlənilirsə ləğv qadağandır.

## 2026-12-26 — P18 backend: deduplicate scoped order retries and cancel before payment
- Nə edildi: Müştəri və UUID üzrə unikal sifariş, eyni cəhdə cari statuslu dondurulmuş sifariş, fərqli məzmuna 409. Sahib yalnız ödənişsiz və ya uğursuz ödənişli created sifarişini ləğv edə bilər.
- Necə yoxlandı: 927 test / 13046 təsdiq; Pint, Composer, iki audit, stack, Flutter 245+34+9, Node 26, Python 2. Birdəfəlik PostgreSQL-də 20 miqrasiya, əvvəlki sətrin qorunması, boş rollback/reapply və açarlı rollback qadağası yoxlandı.
- Sərhəd: Əsas baza dəyişməyib. Miqrasiyanı tətbiq etmədən açarlı sorğu göndərməyin. Kupon bərpa edilmir, ləğv geri ödəniş deyil.

## 2026-12-27 — P18: protect checkout retries and confirm unpaid cancellation
- Nə edildi: Sifarişin təsdiqi itərsə eyni açarla əl ilə təkrar, ödənilməmiş sifarişin təsdiqli ləğvi, statusun yenilənməsi və ləğv ilə geri ödənişin fərqi AZ/EN/RU ekranlarında.
- Necə yoxlandı: İlk 117+4 Flutter yoxlaması, P17 arxivində və P18-də ayrıca PostgreSQL, iki paralel yarış; son 257+34+9 Flutter, backend 927/13046, Node 26 və Python 2 keçdi.
- Sərhəd: Cəhd hesab və dəyişməmiş yaddaşdakı səbətlə məhduddur. Proses bağlananda tarixçəni yoxlayın. Real ödəniş və fiziki sınaq yoxdur.

## 2026-12-27 — P19: generate the two-app AZ EN RU review sheet
- Nə edildi: Hər iki tətbiqin AZ/EN/RU ARB fayllarından docs/i18n/REVIEW.md yaradan skript, --check və 4 regresiya sınağı əlavə edildi.
- Necə yoxlandı: 194+60 açar, çatışmayan 0, EN ilə eyni 10, uzunluq siqnalı 15; iki çıxış eyni, köhnə nüsxə rədd edildi. Backend 927, Flutter 300, Node 26, Python 6.
- Sərhəd: İşarələr redaktor üçündür, tərcümə xətası və ya ekran daşması sübutu deyil. İslamın rəyi olmadan mətnlər dəyişməyib.

## 2026-12-27 — P20: prepare Android field protocol and blank human results
- Nə edildi: İki-üç Android telefonunda Muradın keçirəcəyi sınaq üçün docs/verification/devices.md: hazırlıq, 14 addım, gözlənilən nəticələr və boş hesabat.
- Necə yoxlandı: Addımların ardıcıllığı, 8 sütunlu 3 boş sətir və pilot keçidi yoxlandı; 927 backend, 300 Flutter, 26 Node, 6 Python testi keçdi.
- Sərhəd: Yalnız protokol hazırdır. Real sınaq keçirilməyib; Murad nəticə yazanadək P20 cihaz qəbulu açıqdır.

## 2026-12-27 — P21: align both Flutter apps with the approved Resto design
- Nə edildi: Hər iki tətbiqdə ortaq açıq/qaranlıq tema, rəng, tipoqrafiya və ikonlar; müştəri kartları, QR, menyu, səbət, ödəniş, status, profil və mətbəx görünüşü yeniləndi. Q8 bağlandı; docs/design/ALIGNMENT.md və 9 yeni Android PNG əlavə edildi.
- Necə yoxlandı: Backend 927/13046, Pint, Composer validate/audit (installed + locked), stack, Flutter analyze və 269+37+11 test, Node 26, Python 6, i18n və release statik yoxlamaları keçdi. AZ/EN/RU, 200% mətn, iki tema; API 36 emulyatorunda 9 fərqli 1080×2160 kadr və RU gecə görünüşü yoxlandı.
- Sərhəd: LOCAL sınaq bazası və qonaq səbəti; ödəniş, real cihaz, iOS build, imzalama və mağaza təsdiqi yoxdur. P20 cihaz qəbulunu Murad qeyd edəcək.

## 2027-01-01 — Pilot: resolve five Composer security advisories
- Nə edildi: Yalnız dörd paket yeniləndi: egulias/email-validator 4.0.7, league/commonmark 2.12.2, nette/utils 4.1.7, predis/predis 3.9.0. Audit və CI qaydaları dəyişmədi.
- Necə yoxlandı: Composer validate --strict, keşsiz audit (installed, locked, no-dev): 5 xəbərdarlıqdan 0-a; PHP 8.4.28-də 940 test/13098 təsdiq, Pint, ayrıca PostgreSQL/PostGIS-də 20 miqrasiya, health 200 və Redis yoxlaması keçdi. Flutter 269+37+11, Node 26, Python 6 keçdi.
- Sərhəd: Dörd paket PHP 8.3-ü dəstəkləyir, amma mövcud 16 Symfony paketi PHP ≥8.4.1 tələb edir. PHP 8.3 runtime və VPS-də yerləşdirmə yoxlanmadı.

## 2027-01-01 — QA: login, profile and logout lifecycle
- Nə edildi: Geri qayıdışdan, çıxışdan və ya başqa girişdən sonra gecikmiş təsdiq cavabı yeni sessiya yaratmır. Giriş və profil üçün dəqiq HTTP statusu, telefon uyğunluğu və token formatı yoxlanır; statusu dəqiq tələb edən sorğular yönləndirməni izləmir.
- Necə yoxlandı: Əvvəl 14 reqressiya sınağı uğursuz oldu, düzəlişdən sonra hamısı keçdi. 75 hədəfli sınaq, Flutter 283+37+11, üç analiz, offline lock, lokalizasiya generasiyası, format və git diff --check keçdi. Mətbəx testində çıxış cavabı müqaviləyə uyğun 204 oldu.
- Sərhəd: Sintetik cavablar və yaddaş sınaqlarıdır. Serverə çatmış təsdiq geri çağırılmır; artıq başlanmış cihaz yaddaşı yazısı kəsilmir. Real cihaz, canlı giriş və provayderlər yoxlanmadı.
