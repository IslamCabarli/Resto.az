# Resto.az

Bakı restoranları üçün mobil QR-menyu, sifariş və ödəniş layihəsi. Məhsul yalnız Android/iOS üçündür; ayrıca veb tətbiqi yoxdur.

**Yeganə plan və tapşırıq statusu: [docs/MASTER_PLAN.md](docs/MASTER_PLAN.md).** Qərar sahibi və tək developer Muraddır (`mmmurto`). Tarixi handoff sualları yeni planı əvəz etmir. Real SMS, ödəniş/payout və production hələ yoxdur.

## Qovluqlar

- `backend/` — Laravel 13 API; T01 yalnız development mühitidir, biznes endpoint-ləri sonrakı tapşırıqlardır.
- `infra/` — layihəyə məxsus Docker development mühiti.
- `docs/api/openapi.yaml` — API kontraktı; dəyişiklik yalnız ayrıca `contract/<topic>` PR seriyası ilə.
- `docs/design/` — vizual istinad maketləri; gələcək ekranın PNG-si onun implementasiyası deyil.
- `docs/handoff/LOG.md` — hər PR üçün üçsətirlik iş jurnalı.
- `apps/customer/` — mövcud Flutter müştəri tətbiqi; real auth T03, restoran backend keçidi T07-dədir.
- `apps/restaurant/` — mətbəx tablet tətbiqi üçün yer (T19).
- `packages/` — paylaşılmış Flutter kodu (T18).

## Git qaydası

2026-12-11 Murad təsdiqi: tapşırıqlar eyni söhbətdə ardıcıl davam edir, bir anda yalnız bir master-plan tapşırığı işlənir; yeni söhbət açmaq məcburi deyil. `develop`-dan `infra/<topic>`, `be/<topic>`, `app/<topic>` və ya `contract/<topic>` branch-i aç, kiçik commit-lər et, PR-ı yalnız `develop`-a yönəlt. Lokal yoxlamalar (T04-dən sonra CI də) keçəndə öz PR-ını merge et və task branch-ini sil. `main`/`develop`-a birbaşa push və force push yoxdur. `main`-ə yalnız T25 release mərhələsində `develop` birləşdirilir. Bu iş qaydasıdır; aktiv GitHub branch protection/admin səlahiyyəti olduğu iddia edilmir.

`.env`, açarlar, tokenlər, real SMS/ödəniş məlumatları və signing keystore git-ə düşməməlidir. Mövcud migration redaktə edilmir, yenisi əlavə olunur.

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

Gözlənilən: `http://127.0.0.1:8000` Laravel-in lokal başlanğıc səhifəsini açır. Bu, istifadəçi üçün veb məhsul deyil, development yoxlamasıdır. T01-də `/api/v1/health`, auth və restoran endpoint-ləri hələ implementasiya edilməyib; `/health` T02 işidir. Server artıq işləyirsə, ikinci dəfə başlatma.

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

## Mobil tətbiq

Tam göstərişlər `apps/customer/README.md`-dədir. Android emulyatoru mock-a `http://10.0.2.2:4010/api/v1`, gələcək real lokal API-yə `http://10.0.2.2:8000/api/v1` ilə çıxır. T01 tətbiqin mock konfiqurasiyasını dəyişmir. Release API URL-i HTTPS olmalıdır.

App yoxlamaları (`apps/customer/` içində): `flutter analyze` və `flutter test`. Backend yoxlamaları yuxarıdakı PHP konteyner komandalarıdır. Hər dəfə yeni tapşırıq açmazdan əvvəl master planın statusunu yoxla.
