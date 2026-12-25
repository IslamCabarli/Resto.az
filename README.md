# Resto.az

Bakı restoranları üçün mobil QR-menyu, sifariş və ödəniş layihəsi. Məhsul yalnız Android/iOS üçündür; ayrıca veb tətbiqi yoxdur.

**Yeganə plan və tapşırıq statusu: [docs/MASTER_PLAN.md](docs/MASTER_PLAN.md).** Qərar sahibi və tək developer Muraddır (`mmmurto`). Tarixi handoff sualları yeni planı əvəz etmir. Real SMS, ödəniş/payout və production hələ yoxdur.

## Qovluqlar

- `backend/` — Laravel 13 API; T01 development mühiti, T02 API bazası, T03 OTP/Sanctum auth və T05 public restoran detail/menu/QR resolution. T06 public siyahı, axtarış və büdcə yenilənməsini əlavə edir.
- `infra/` — layihəyə məxsus Docker development mühiti.
- `.github/workflows/ci.yml` — T04 backend/Flutter GitHub CI; deployment deyil.
- `docs/api/openapi.yaml` — API kontraktı; dəyişiklik yalnız ayrıca `contract/<topic>` PR seriyası ilə.
- `docs/design/` — vizual istinad maketləri; gələcək ekranın PNG-si onun implementasiyası deyil.
- `docs/handoff/LOG.md` — hər PR üçün üçsətirlik iş jurnalı.
- `apps/customer/` — mövcud Flutter müştəri tətbiqi; T03 real auth, T07 real restoranlar. Lokal işə salmaq üçün [app təlimatı](apps/customer/README.md).
- `apps/restaurant/` — mətbəx tablet tətbiqi üçün yer (T19).
- `packages/` — paylaşılmış Flutter kodu (T18).

## Git qaydası

2026-12-11 Murad təsdiqi: tapşırıqlar eyni söhbətdə ardıcıl davam edir, bir anda yalnız bir master-plan tapşırığı işlənir; yeni söhbət açmaq məcburi deyil. `develop`-dan `infra/<topic>`, `be/<topic>`, `app/<topic>` və ya `contract/<topic>` branch-i aç, kiçik commit-lər et, PR-ı yalnız `develop`-a yönəlt. Lokal yoxlamalar və eyni exact PR head üçün hər iki GitHub CI job-u keçəndə öz PR-ını merge et və task branch-ini sil. `main`/`develop`-a birbaşa push və force push yoxdur. `main`-ə yalnız T25 release mərhələsində `develop` birləşdirilir. Bu iş qaydasıdır; aktiv GitHub branch protection/admin səlahiyyəti olduğu iddia edilmir.

**T03 acceptance:** [Backend #16](https://github.com/IslamCabarli/Resto.az/pull/16) və [app #17](https://github.com/IslamCabarli/Resto.az/pull/17) əvvəl cihaz QA-sı təxirə salındığı üçün Draft idi. Murad sonradan fiziki Android telefonla USB QA-sını təsdiqlədi: real LOCAL API login, eyni installed APK ilə restart/session, server logout/401 və invalid-session cleanup keçdi. Formal tamamlanma hər iki checked PR-in `develop`-a merge olunmasını tələb edir; cari GitHub statusu və merged develop master-plan checkbox-ı əsasdır. Unit/HTTP və native sübut ayrı saxlanılır.

`.env`, açarlar, tokenlər, real SMS/ödəniş məlumatları və signing keystore git-ə düşməməlidir. Mövcud migration redaktə edilmir, yenisi əlavə olunur.

## T04 — GitHub CI

[PR #18](https://github.com/IslamCabarli/Resto.az/pull/18) üçün faktiki [RED run](https://github.com/IslamCabarli/Resto.az/actions/runs/48960312259) və müvəqqəti test silinəndən sonrakı [GREEN run](https://github.com/IslamCabarli/Resto.az/actions/runs/48960630904) var. Hər iki hosted job yaşıl keçib: backend **225 test / 3587 assertion**, Pint 70, strict Composer validate və istisnasız iki audit; Flutter analyze və **103 test**. PostgreSQL/PostGIS migration + DB-health smoke ayrıca real servisdədir; 225 testin SQLite izolyasiya qoruyucuları dəyişməyib.

Workflow `develop` PR-ları və `develop` push-larında işləyir, token yalnız `contents: read`-dir; action SHA-ları, Composer 2.11.3 və Flutter 3.50.1 arxiv checksum-u pinlənib. Host `.env`/açar/DB və telefon dəyişmir, production secret/deploy/native CI testi yoxdur. Yekun docs head-i də yaşıl yoxlanıb #18 yalnız `develop`-a merge ediləndə T04 formal tamamlanır. Ətraflı sübut və sərhədlər: [T04 verification](docs/verification/T04_CI.md).

## T11 — Restoran işçilərinin sifarişləri

İşçinin hesabı və üzvlüyü eyni restorana aid olmalıdır. İşçi öz restoranının sifarişlərini statusa görə süzə və icazə verilən mərhələyə keçirə bilər. Ödəniş və geri ödəniş bu əməliyyatlara daxil deyil. [API və paralel sorğuların yoxlanması](docs/verification/T11_STAFF_ORDERS.md).

## T08 — Müştəri sifarişləri

Sanctum ilə `POST /api/v1/orders` sifarişi yaradır; `GET /api/v1/orders` və `GET /api/v1/orders/{orderId}` yalnız öz sifarişlərini qaytarır. Hesablamalar serverdə qəpiklə aparılır, sifariş verilən anın qiymətləri saxlanılır. [Qaydalar və real DB/HTTP yoxlamaları](docs/verification/T08_ORDERS.md). Ödəniş ayrıca mərhələdir.

## T07 — Real restoran məlumatları

Android emulator üçün `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1` açıq verilməlidir. [P01 mühit ayarları](docs/release/README.md). Real siyahı, detallar və rəylər üçün `DISCOVERY_API_BASE_URL` verməyin; yalnız istəyə bağlı debug mock üçündür. [Android yoxlaması və məhdudiyyətlər](apps/customer/verification/t07-real-discovery.md).

## T06 — Restoran axtarışı və büdcə

Koordinatlarla nümunə: `GET /api/v1/restaurants?lat=40.4&lng=49.8&radius_m=3000&sort=distance&per_page=10`. Koordinatsız məsafə null-dır. Büdcə qəpiklədir; menyu dəyişdikdə avtomatik yenilənir. Mövcud bazanın hesablanması üçün `php artisan restaurants:recalc-prices` əmri Docker PHP konteynerində işlədilir. [Qaydalar və sınaqlar](docs/verification/T06_SEARCH_BUDGET.md).

## T05 — Restoran, menu və QR backend

[Backend PR #20](https://github.com/IslamCabarli/Resto.az/pull/20) və ayrıca contract [#19](https://github.com/IslamCabarli/Resto.az/pull/19)/[#21](https://github.com/IslamCabarli/Resto.az/pull/21) seriyası. Public `GET /api/v1/restaurants/{id}`, `GET /api/v1/restaurants/{id}/menu`, `GET /api/v1/tables/resolve?token=...` implement edilib. AZ/EN/RU→AZ fallback, active-only404, whitelist edilmiş payload, nullable cover/distance, integer qəpik və ən yüksək aktiv endirim (stack edilmir) saxlanılır. QR tokeni cavaba/log-a çıxmır; invalid input422, unknown/inactive404, limit255 simvoldur.

Yalnız LOCAL üçün idempotent demo: **5 uydurma Bakı restoranı, 20 kateqoriya, 140 məhsul, 30 masa, 5 kitchen staff**, üçdilli mətn və 15 endirim. Bunlar real biznes/ünvan/əməkdaşlıq iddiası deyil. Yeni/uyğun lokal bazada migration-dan sonra `docker compose -f infra/docker-compose.yml exec -T php php artisan db:seed --no-interaction` istifadə edilə bilər; collision/edited demo content zamanı təhlükəsiz imtina edir — mövcud data-nı silib/resetləmə. Təkrarda QR, ID və endirim tarixləri dəyişmir; tarixlər ilk seed-də yaranır, sonradan avtomatik uzadılmır.

Faktiki yoxlamalar: **431 test / 7741 assertion**, Pint115, strict Composer validate/iki uncached audit/dev-stack, Flutter analyze/103 test; ayrıca disposable realPG **53 HTTP** və əsas lokal DB-də **26 read-only HTTP** case. Əsas DB-də dörd additive migration və iki seed mövcud bir admini, user sütun/indexlərini, OTP/token rows və env/key-ni qorudu; beş staff əlavə edildi. Static P2 düzəlişləri bağlanıb, GitHub approval kimi təqdim edilmir. Detallar: [T05 verification](docs/verification/T05_RESTAURANTS_MENU.md).

Formal T05 checkbox və **5/25 tapşırıq** yalnız PR20-nin son exact-head yaşıl CI/checked merge-i ilə `develop`-da qüvvəyə minir; yekun SHA/run/merge metadata PR-də saxlanılır. Bu məhsul-hazırlıq faizi deyil. **Mobil discovery hələ mock-dur; real backend keçidi T07, list/search/recalc/GIST T06-dır.** Native/SMS/payment/reviews/deployment işi bu tapşırıqda görülməyib.

## Local run — Windows / PowerShell

### 1. Tələblər

Docker Desktop açıq və **Linux containers / WSL2** mühərriki işlək olmalıdır:

```powershell
docker version
docker compose version
```

`docker version` həm Client, həm Server göstərməlidir. Muradın 2026-12-10 təsdiqi ilə PHP 8.4 + Composer layihənin `infra/php/Dockerfile` konteynerindədir: hosta PHP, Composer və ya Laragon qurmaq lazım deyil. Runtime `pdo_pgsql`, `pgsql` və testlər üçün SQLite dəstəyi verir. Meilisearch bu T01-ə daxil deyil.

Bütün aşağıdakı komandaları **repo kökündə — `Resto.az/` içində** işlət.

### 2. Portlar və məlumatların qorunması

Yalnız host loopback-ə bağlanır: PostgreSQL `127.0.0.1:5432`, Redis `127.0.0.1:6379`, API `127.0.0.1:8000`. `resto/resto/resto` DB/user/password yalnız lokal demo üçündür; internetə və production-a çıxarma.

5432 başqa proqrama məxsusdursa, onu dayandırma. İstifadə olunmayan host portunu ignored `infra/.env` ilə seç. Muradın hazırkı kompüterində 5432 başqa prosesdədir və bu lokal ayar istifadə olunur:

```powershell
# Yalnız infra/.env hələ yoxdursa; mövcud faylı kor-koranə əvəz etmə.
if (-not (Test-Path infra/.env)) {
    Set-Content -Path infra/.env -Value 'RESTO_DB_PORT=15432' -Encoding ascii
}
```

Bu host portudur; konteynerdə DB yenə `db:5432`-dir. PHP servisi `DB_HOST=db`, `REDIS_HOST=redis` verir. Digər `.env` dəyərləri backend faylından oxunur. `resto-dev` ayrı Compose layihəsidir; başqa layihələrin konteyner/volume-larını dəyişmə. Başqa Docker DB-si ilə bu layihənin DB-sini qarışdırma.

### 3. Təmiz clone-da ilk qurulum

```powershell
# Bu blok yalnız backend/.env olmayan təmiz clone üçündür.
if (Test-Path backend/.env) { throw 'Mövcud .env qorunur. İlk qurulum blokunu təkrarlama; aşağıdakı gündəlik istifadəyə bax.' }
Copy-Item backend/.env.example backend/.env

docker compose -f infra/docker-compose.yml up -d --build --wait
docker compose -f infra/docker-compose.yml exec -T php composer install --no-interaction
docker compose -f infra/docker-compose.yml exec -T php php artisan key:generate --no-interaction
docker compose -f infra/docker-compose.yml exec -T php php artisan migrate --no-interaction
```

Gözlənilən: üç servis healthy, Composer asılılıqları quraşdırılır, tətbiq açarı lokal yaradılır, migration-lar uğurla keçir. `composer run setup` istifadə etmə: skeleton-un həmin script-i bu API işi üçün lazım olmayan Node/frontend qurulumunu da başladır. `.env` və tətbiq açarı commit edilmir. Mövcud açarı dəyişmə; qurulum yarıda qalıbsa, mövcud `.env`-i saxla və yalnız çatışmayan əmri tamamla.

PHP servisi əvvəlcə boş CLI runtime kimi işləyir. **Healthy olması HTTP serverin başladığı demək deyil.** Serveri ayrıca terminalda başlat:

```powershell
docker compose -f infra/docker-compose.yml exec php php artisan serve --host=0.0.0.0 --port=8000 --tries=1 --no-reload
```

`--no-reload` vacibdir: Laravel-in reload rejimi HTTP child prosesindən Docker-in DB_HOST/REDIS_HOST ayarlarını süzə bilər. Bu flag servis hostlarını saxlayır; `.env` dəyişəndə serveri özün yenidən başlat. `--tries=1` başqa porta səssiz keçidin qarşısını alır.

Gözlənilən: `http://127.0.0.1:8000` Laravel-in lokal başlanğıc səhifəsini açır. Bu, istifadəçi üçün veb məhsul deyil, development yoxlamasıdır. Public `/api/v1/health` real DB-ni yoxlayır; auth/logout və T05 restoran detail/menu/QR endpoint-ləri realdır; restaurant list/search T06-dır. Server artıq işləyirsə, ikinci dəfə başlatma. Windows bind-mount cold boot gecikə bilər: bir saniyəlik readiness retry-ləri ilə serveri yükləmək əvəzinə bir sorğuya kifayət qədər vaxt ver; yekun host health 4.2 saniyədə 200 qaytardı.

### 4. Yoxlama komandaları

```powershell
docker compose -f infra/docker-compose.yml ps
docker compose -f infra/docker-compose.yml exec -T php php -v
docker compose -f infra/docker-compose.yml exec -T php composer --version
docker compose -f infra/docker-compose.yml exec -T db psql -U resto -d resto -c 'SELECT PostGIS_Version();'
docker compose -f infra/docker-compose.yml exec -T redis redis-cli ping
docker compose -f infra/docker-compose.yml exec -T php php tools/verify-dev-stack.php
docker compose -f infra/docker-compose.yml exec -T php php artisan migrate:status
docker compose -f infra/docker-compose.yml exec -T php php artisan test
docker compose -f infra/docker-compose.yml exec -T php ./vendor/bin/pint --test
docker compose -f infra/docker-compose.yml exec -T php composer validate --strict
docker compose -f infra/docker-compose.yml exec -T php composer audit
```

Gözlənilən: PHP 8.4.x, Dockerfile-də sabitlənmiş Composer 2.11.3, PostGIS 3.4.x, Redis `PONG`, bütün migration-lar Ran, testlər və Pint uğurlu. PHPUnit-in standart test bağlantısı isolated SQLite `:memory:`-dir; migration testləri PostgreSQL SQL-i, səhv real DB konfiqurasiyasının rəddini və təhlükəsiz rollback qaydasını mock ilə yoxlayır. SQLite yalnız testing mühitində buraxılır; real runtime səhv driver ilə səssiz davam etmir. Real PostgreSQL/PostGIS və Redis ayrıca yuxarıdakı komandalarla yoxlanmalıdır; SQLite testinin keçməsi real DB sübutu deyil. PostGIS migration-ının `down()` metodu əvvəlcədən mövcud/shared extension-u silmir və digər schema məlumatlarını cascade ilə dağıtmır.

`tools/verify-dev-stack.php` yalnız `APP_ENV=local` mühitində real PostgreSQL/PostGIS və Predis bağlantısını, Redis cache round-trip və nonce ilə ayrılmış queue push/pop/delete əməliyyatını yoxlayır. JSON-da versiyalar, `PONG` və iki `true` görünməlidir. Yalnız öz müvəqqəti cache/queue məlumatını təmizləyir; istifadəçi məlumatı dəyişmir, job handler və worker icra edilmir. Uğursuz yoxlama non-zero exit qaytarır.

### Security yoxlaması — 2026-12-11

Laravel minimumu `^13.46`-dır. Composer advisory bloklaması və audit fail qaydası aktivdir; mənbə əlçatmazlığı da səssiz keçilmir. **Heç bir package/advisory/severity ignore konfiqurasiya edilməyib.**

2026-12-10-da iki ziddiyyətli metadata xəbərdarlığı üçün dar istisna təsdiqlənsə də, Laravel 13.46.0 quraşdırıldıqdan sonra 2026-12-11 təzə, istisnasız installed/locked audit 0 xəbərdarlıq qaytardı; buna görə istisnalar yekun konfiqurasiyada saxlanılmadı. Yeni finding çıxsa, onu həll et — auditi söndürmə və səssiz ignore əlavə etmə. T23/release-dən əvvəl yenidən audit et. Policy sintaksisi Dockerfile-də sabitlənmiş Composer 2.11.3 ilə yoxlanıb; layihənin Docker Composer runtime-ından istifadə et.

### 5. Gündəlik istifadə

```powershell
docker compose -f infra/docker-compose.yml up -d --wait
# HTTP server dayanıbsa, ayrıca terminalda artisan serve komandasını başlat.
# Sxemada yeni migration varsa:
docker compose -f infra/docker-compose.yml exec -T php php artisan migrate --no-interaction
```

Konteynerləri saxlayıb məlumatı qorumaq üçün `docker compose -f infra/docker-compose.yml stop`; yenidən başlatmaq üçün `up -d --wait`. `down` named volume-ları saxlayır. **`down --volumes`, volume silmək və `migrate:fresh` mövcud məlumatı poza bilər; adi iş axınında istifadə etmə.**

## API bazası — T02

T02 mərhələsində tətbiq koduna yalnız `GET|HEAD /api/v1/health` əlavə edilmişdi; test fixture route-ları tətbiqə daxil edilmir. Bu T03 namizədinin əlavə auth route-ları aşağıdadır. Health public-dir, Bearer token istəmir və `SELECT 1` uğurla icra ediləndə dəqiq `{"status":"ok"}` qaytarır. Bu operational cavab ümumi `data` qaydasının master plandakı istisnasıdır. DB əlaqəsi/sorğusu uğursuzdursa, təhlükəsiz `503` qaytarılır; SQL, host, açar, exception/stack məlumatları cavaba düşmür. Cavab `Cache-Control: no-store, private` daşıyır.

```powershell
Invoke-RestMethod http://127.0.0.1:8000/api/v1/health
curl.exe -i -H "Accept-Language: ru" -H "Accept: text/html" http://127.0.0.1:8000/api/v1/not-a-route
curl.exe -i -X POST http://127.0.0.1:8000/api/v1/health
docker compose -f infra/docker-compose.yml exec -T php php artisan route:list --path=api
```

Gözlənilən: health `200` və `status: ok`; olmayan route `404`, JSON `code/message/errors`; POST health `405` və `Allow: GET, HEAD`. API xətaları `Accept: text/html`/başlıq olmadan da JSON-dur. Validation üçün `errors` sahə → mesaj siyahısı object-idir; digər xətalarda `{}`-dir. 401/403/404/409/422/429/503 və gözlənilməyən 500 təhlükəsiz mətnlə cavablandırılır; `Retry-After`, `Allow` kimi protokol başlıqları qorunur. Real API error log-u yalnız sabit mesaj və status/code saxlayır, request/telefon/token/raw exception yazmır.

`Accept-Language` az/en/ru (regional və keyfiyyət çəkili formalar daxil) seçir; başlıq yoxdursa və ya dəstəklənmirsə **az**. `Content-Language` və `Vary: Accept-Language` görünür. Mövcud lokal `.env` English olsa belə API default/fallback az-dır; şəxsi `.env` yenidən yazılmır. Dil/fallback hər request-dən sonra bərpa edilir. Yeni konfiqurasiya nümunəsində `APP_LOCALE=az`, `APP_FALLBACK_LOCALE=az`-dır.

Gələcək output resource-ları `ApiResource`-dan törəyib `toArray()` içində yalnız public sahələri açıq seçməlidir; baza modelin bütün məlumatını avtomatik dump etmir. `YourResource::collection($query->paginate(...))` contract-dakı `data` və dəqiq `meta: {page, per_page, total}` qaytarır. Simple/cursor paginator total vermədiyindən bu helper-də qəbul edilmir. Paginasiyasız/nested collection-lar dəstəklənir, `_minor` integer dəyərləri dəyişdirilmir.

T02 yoxlamaları: 95 backend test/2172 assertion, Pint 45 fayl; ayrıca real PostgreSQL HTTP health, AZ/EN/RU routing xətaları və primary DB-yə toxunmayan ayrı prosesdə həqiqi bağlantı uğursuzluğu ilə təhlükəsiz HTTP 503. SQLite unit/feature sınaqları real PostgreSQL sübutundan ayrıdır. `/auth/logout` artıq kontraktda/mock-da var, amma real endpoint/token revocation **yalnız T03-dədir**. Yeni paket, migration və real auth əlavə edilməyib. CI T04 işidir.

## Real auth — T03 (lokal və fiziki Android acceptance keçib)

`be/auth-otp` namizədində public `POST /api/v1/auth/otp/request` (204), `POST /api/v1/auth/otp/verify` (top-level `token`, `user`), bearer `GET|HEAD /api/v1/me`, `PATCH /api/v1/me` (`data`) və `POST /api/v1/auth/logout` (204) var. Logout yalnız cari tokeni silir; `/me` yalnız öz istifadəçisinin `name`/`locale` sahələrini dəyişir. Cookie/session auth və Sanctum SPA/CSRF route-u aktiv deyil.

OTP: hash-only, 5 dəqiqə, maksimum 5 verify cəhdi; request hər telefon **və** IP üçün 3/600 saniyədir. `123456` yalnız `APP_ENV=local`-dır; `SMS_DRIVER=log` yalnız local/staging-də şəxsi məlumatsız hadisə yazır; kodu göstərmir, SMS göndərmir. Local xaricində standart `none`-dır (503). Staging-də sabit kod işləmir. [Real SMS üçün tələblər](docs/sms/PROVIDER_CHECKLIST.md).

Mövcud `.env`/açarı saxlayaraq yeni migration-ları tətbiq et. Yalnız lokal demo admin üçün seeder idempotentdir və mövcud istifadəçini adminə yüksəltmir:

```powershell
docker compose -f infra/docker-compose.yml exec -T php php artisan migrate --no-interaction
docker compose -f infra/docker-compose.yml exec -T php php artisan db:seed --class=AuthDemoSeeder --no-interaction
docker compose -f infra/docker-compose.yml exec -T php php artisan route:list --path=api/v1
```

Yeni istifadəçi telefonla guest kimi yaranır; legacy user sütunları/indeksləri saxlanılır. T03-də deferred olan nullable `restaurant_id` FK-sı və staff demo məlumatları parent restoran sxemi ilə T05-də əlavə olundu. Köhnə migration dəyişdirilməyib.

Yekun lokal yoxlamalar: **225 backend test / 3587 assertion**, Pint 70 fayl, strict Composer validate və istisnasız installed/locked audit 0. Real PostgreSQL/Redis ilə üç ayrı PHP serverində paralel verify yalnız bir token verdi, beş səhv cəhd saxlanıldı və paralel request-lər 204/204/204/429 verdi. Əsas host `127.0.0.1:8000` OTP → `/me` → logout → köhnə token 401 keçdi. Bunlar Flutter/emulator və real SMS sübutu deyil. Təfərrüat: [T03 verification](docs/verification/T03_AUTH.md). Bunlar T03 lokal nəticələridir; ayrıca GitHub CI sübutu T04 bölməsindədir.

## Mobil tətbiq

`app/real-auth` PR-ində əsas `API_BASE_URL=http://10.0.2.2:8000/api/v1` real auth-a gedir. Muradın təsdiq etdiyi explicit debug-only `DISCOVERY_API_BASE_URL=http://10.0.2.2:4010/api/v1` yalnız public restoran list/detail/reviews üçündür; override yoxdursa main API istifadə olunur, şəbəkə xətasında gizli mock fallback yoxdur. Ayrı public client secure token oxumur və Authorization/cookie ötürmür. Profile/release override-ı rədd edir; release main URL HTTPS olmalıdır. T07-də discovery override çıxarılır.

App təlimatı və faktiki cihaz sübutu `apps/customer/README.md` və `apps/customer/verification/t03-real-auth.md` fayllarındadır. `flutter analyze` təmiz, **103 test** keçib. Fiziki Samsung SM-S9480 / Android 16 API 36-da eyni APK ilə dörd mərhələ keçdi: real login, secure-storage restore + server logout/old-token 401, signed-out restart, startup invalid-session cleanup. APK SHA və ayrı PID-lər sənədləşdirilib; mərhələlər arasında reinstall/data-clear olmayıb. İlk uğursuz native run fixture fokus regresiyasını tapdı və ayrıca testlə düzəldildi; production app/backend məntiqi dəyişmədi. Sonra normal `lib/main.dart` APK-sı bərpa edildi. USB üçün debug main `http://127.0.0.1:8000/api/v1`, public mock `http://127.0.0.1:4010/api/v1`, həmin portlarda targeted `adb reverse` istifadə olunur; host loopback və release HTTPS qoruması saxlanılır. Real SMS, iOS və CI sübutu deyil. App yoxlamaları: `flutter analyze`, `flutter test`. Növbəti tapşırıqdan əvvəl master planın statusunu yoxla.
