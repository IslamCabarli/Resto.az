# Resto · iki aylıq staging və restoran pilotu üçün VPS

**Tövsiyə: 4 sabit vCPU, 8 GiB RAM, 80 GiB NVMe, sabit ictimai IPv4.** Məhdud pilot üçün 2 vCPU variantı da sınağa dəyər. İki plandan heç biri 200 paralel müştəriyə zəmanət vermir. Alış və hesab açılışı edilməyib; seçim Murad və İslamındır.

| Xidmət | Boşda orta MB | 200 VU pik MB | 200 VU pik CPU % | Boşda pik MB | Boşda pik CPU % |
|---|---:|---:|---:|---:|---:|
| db · PostgreSQL/PostGIS | 63,31 | 112,72 | 1079,13 | 64,18 | 10,14 |
| redis | 5,66 | 10,75 | 40,56 | 5,99 | 4,91 |
| gateway · nginx/TLS | 26,48 | 53,14 | 108,07 | 26,68 | 0,02 |
| api-a | 36,42 | 76,44 | 549,98 | 37,18 | 0,01 |
| api-b | 35,77 | 74,51 | 580,22 | 36,44 | 0,00 |
| worker | 34,96 | 33,90 | 18,65 | 35,46 | 6,83 |
| monitor | 8,02 | 7,38 | 0,00 | 8,48 | 0,00 |
| reverb | 34,78 | 34,77 | 0,37 | 35,30 | 0,00 |
| **8 xidmət birlikdə** | 245,40 | 399,79 | 2263,93 | 248,33 | 10,85 |

Son sınaq, 27 dekabr 2026, 09:34 UTC. 1 MB = 10⁶ bayt. Docker stats-da 100% bir məntiqi CPU-dur; **2 263,93% ≈ 22,64 CPU**. Cəm eyni ölçmə turundakı səkkiz dəyərin cəminin pikidir, fərdi piklərin cəmi deyil. Boşda 4, k6 çağırışı zamanı 5 tam ölçmə (təxminən 2 saniyə ara ilə). Bunlar müşahidə olunan piklərdir; qısa sıçrayışlar görünməyə bilər. Boşda da healthcheck işləyir. k6, əməliyyat sistemi, Docker daemon, build və backup cədvələ daxil deyil.

**Niyə 4 vCPU?** 20 paralel müştəri ilə eyni qısa sınaqda 2-dən 4 CPU-ya keçəndə HTTP p95 813 ms-dən 371 ms-ə düşdü. Əsas yük PG və iki API üzərindədir. 399,79 MB pik RAM-ın iki qatı 799,58 MB-dır. 8 GiB seçimi bu həddi aşır; qalan yer OS, fayl keşi, PostgreSQL, paralel proseslər, image yığımı və ehtiyat nüsxə üçündür. Onların birlikdə piki **yoxlanmadı**.

## MINIMUM və RECOMMENDED

**Provayderə sorğu (1–3 restoran, 5–20 masa/restoran, onlarla eyni vaxtlı müştəri, 1–3 mətbəx planşeti, iki aylıq pilot):** iki tarifin bütün xərclər daxil aylıq qiymətini, sınaq müddətini və IP dəyişmədən yüksəltmə şərtlərini göndərin. Aşağıdakılar **alış tələbləridir**, ölçülmüş trafik və ya verilmiş performans zəmanəti deyil.

| Tələb | MINIMUM · məhdud pilot | RECOMMENDED · pilot üçün |
|---|---|---|
| CPU | 2 sabit vCPU, qısamüddətli kreditli plan yox | 4 sabit vCPU, mümkün olduqda ayrılmış pay |
| RAM | 4 GiB | 8 GiB |
| Disk | 50 GiB davamlı SSD | 80 GiB davamlı NVMe |
| Şəbəkə | ən azı 100 Mbit/s, ayda 500 GB çıxış | 1 Gbit/s port, ayda 1 TB çıxış |
| Swap | 1 GiB şifrəli, yalnız qəza buferi | 2 GiB şifrəli, aşağı swappiness; davamlı swap baş verərsə RAM artırın |

Hər ikisində bir sabit, ayrılmış ictimai IPv4 (qiymətə daxil), SSH açarı, firewall, snapshot imkanı və ayrıca şifrəli kənar arxiv istəyin. OS: [Ubuntu Server 24.04 LTS](https://ubuntu.com/about/release-cycle), x86-64, yeniləmələr, saat sinxronizasiyası, şifrələnmiş disk, [Docker Engine](https://docs.docker.com/engine/install/ubuntu/) + BuildKit və Compose ≥2.24.4. Disk tarifini onluq GB ilə verirlərsə 50/80 GiB üçün ən azı 54/86 GB istəyin. Yalnız bu layihəni yerləşdirin. DB və Redis-i ayrıca serverə çıxarmaq bu sınaq üçün tələb deyil.

- **Minimumun şərti:** bir restoranla başlayın. CPU və disk intensiv build, backup və bərpanı demo vaxtı ilə üst-üstə salmayın. Sürətli yüksəltmə imkanı yoxdursa bu planı seçməyin. 200 VU pikini bu maşında eyni gecikmə ilə qarşılamaq vədi verilmir.
- **Disk planı (büdcə, ölçmə deyil):** 50 GiB üçün OS və swap 12, image/build/əvvəlki versiya 12, PG/WAL və Redis 8, lokal arxiv 5, log 3, boş yer 10 GiB. 80 GiB üçün müvafiq olaraq 16 + 18 + 14 + 10 + 6 + 16 GiB. Sahənin 20%-i qalanda xəbərdarlıq. Gündəlik böyümə, yüklənəcək menyu şəkilləri, log rotasiyası və snapshot hesablanma qaydasını ilk həftə yenidən ölçün. Xarici nüsxə ayrıca büdcədir.
- **Qəbul meyarı (təklif):** server sınağında 20–40 paralel müştəri, 3 planşet, adi pikdə və backup vaxtında ən azı 30 dəqiqə; HTTP və ssenari xətaları ayrı-ayrılıqda <1%, API p95 hədəfi 1,5 s, stabil növbə, OOM və davamlı swap yoxdur. Sonra ayrıca birdəfəlik test mühitində 200 VU müqayisəsi. CPU 5 dəqiqə 70%-i keçirsə, RAM ehtiyatı 25%-dən azdırsa və ya p95 ardıcıl pozulursa əvvəlcə SQL, FPM gözləməsi, CPU steal və disk gecikməsini araşdırın; limiti ölçüyə görə artırın.

## Risklər və açıq suallar

Lokal qısa yük real VPS deyil. TLS trafiki lokal şəbəkədədir; HTTP p95 bağlantı və TLS qurulmasını xaric edir, ssenari vaxtı onları daxil edir. Soyuq açılış ayrıca profillənməyib. Bakı mobil şəbəkəsi, uzaq TLS/WSS, qonşu VM-lər, real disk IOPS, uzunmüddətli yük, böyük menyu/foto trafiki, paralel backup, real növbə və ödəniş yükü, aylıq trafik **yoxlanmadı**. Sınaq 5 restoran/30 masadır, 60 masalı maksimum ssenari deyil. Staging-də SMS söndürülür: HTTP 200 tətbiqdə real girişin işlədiyini göstərmir. P20 və imzalı Android ayrıca qəbul tələb edir. Staging, pilot və ictimai buraxılış eyni şey deyil.

### Şəbəkə, etibar və açıq qərarlar

**Təkcə mobil API və WSS üçün domen şərt deyil.** Bu pilot üçün bir sabit, ayrılmış, birbaşa marşrutlanan ictimai IPv4 tələb edin. Bu, TLS-in yalnız IPv4 ilə işləməsi demək deyil; seçilmiş staging IP rejimi və telefon uyğunluğu üçündür. Dinamik, ortaq NAT arxasındakı və ya geri alınan IP uyğun deyil. IPv4-ün qiymətini, yenidən qurmada saxlanmasını və həmin IP üçün sertifikat almağa icazəni yazılı təsdiq edin. IP dəyişərsə tətbiqlərin ünvanları və QR materialları yenilənməlidir.

| Rəsmi mənbə | Sənəddəki ifadə və Resto üçün nəticə |
| --- | --- |
| [Let's Encrypt · 15 yanvar 2026](https://letsencrypt.org/2026/01/15/6day-and-ip-general-availability) | “Let’s Encrypt supports both IPv4 and IPv6.” “These certificates are valid for 160 hours, just over six days.” İctimai etibarlı sertifikatda ünvanın özü IP SAN olmalıdır. Ad üçün verilmiş sertifikat kifayət deyil. |
| [Certbot və IP](https://letsencrypt.org/2026/03/11/shorter-certs-certbot.html) · [HTTP-01](https://letsencrypt.org/docs/challenge-types/) | “The HTTP-01 challenge can only be done on port 80.” [Server təlimatının](../../infra/README.md) Certbot 5.4+ standalone, IP və shortlived profil yolu uyğundur. Sertifikatı nginx-ə ayrıca quraşdırmaq lazımdır. |
| [Apple · Associated Domains](https://developer.apple.com/documentation/xcode/supporting-associated-domains) | Apple formatı: `<service>:<fully qualified domain>`. “You must host the file using `https://` with a valid certificate and with no redirects.” Universal Links üçün nəzarət edilən DNS adı və Apple CDN-in çata bildiyi AASA planlaşdırın. |
| [Google · Android App Links](https://developer.android.com/training/app-links/verify-applinks) · [Digital Asset Links](https://developers.google.com/digital-asset-links/v1/create-statement) | “For each unique hostname found in the intent filters, Android queries the corresponding websites for the Digital Asset Links file at https://hostname/.well-known/assetlinks.json.” Bu, rəqəmli IP-nin bütün versiyalarda qəbuluna zəmanət vermir. Google: “For a website, the site scheme, host, and port must match exactly.” |

**Praktik qərar:** tətbiqdaxili skan və HTTPS/WSS üçün IP ilə başlamaq olar. Android və iOS-da toxunuşla açılan təsdiqli keçidlər mütləqdirsə, əvvəlcə idarə olunan DNS adı seçin. Təkcə IP ilə Android/iOS assosiasiyası **yoxlanmadı**. Apple və Google faylları müvafiq imza identifikatorları ilə, autentifikasiyasız, yönləndirməsiz 200 qaytarmalıdır. Yalnız tester IP-lərinə açılmış 443 Apple CDN yoxlamasını əngəlləyə bilər. Android-də `adb shell pm get-app-links az.resto.customer` nəticəsini və imzalı tətbiqin soyuq/isti açılışını ayrıca yoxlayın. Səlahiyyət olmadan giriş dairəsini genişləndirməyin. İndilik host dəyişməyin, QR çap etməyin.

- **Firewall:** başlanğıcda bütün giriş bağlıdır. TCP 22 yalnız idarəçi VPN-i və ya seçilmiş IP-lər; TCP 443 yalnız təsdiqlənmiş tester və monitor mənbələri, nginx-in daxili 8443 portuna. TCP 80 yalnız HTTP-01 üçün ictimai əlçatan olmalıdır, hər yenilənmədə də. Orada tətbiqi yayımlamayın. Birbaşa 8443, 9443, 8080, 9000, 5432, 6379 və Docker API açılmır. Provayder və host qaydalarını, varsa IPv6-nı ayrıca, kənardan yoxlayın. Docker portları host qaydalarını keçə bilər. Çıxış: DNS, vaxt sinxronizasiyası, HTTPS ilə paketlər, ACME, monitorinq və ehtiyat nüsxə hədəfi.
- **Real serverdə yoxlanmadı:** IP sahibliyi, port 80, Certbot dry-run, ictimai veriliş, IP SAN, tam zəncir və mobil etibar. İcazədən sonra [GO_LIVE](GO_LIVE.md) üzrə icra edin. Kənar şəbəkədən `openssl s_client -connect $PUBLIC_IP:443 -verify_ip $PUBLIC_IP -verify_return_error </dev/null` və `curl -fsS https://$PUBLIC_IP/api/v1/health` (200, status ok; heç vaxt -k yox), real telefon, WSS handshake və icazəli özəl kanal, [smoke](SMOKE.md), sonra faktiki avtomatik yenilənmə və yeni sertifikatın kənardan görünməsini yoxlayın. Sertifikatı gündə ən azı iki dəfə yoxlayan yeniləmə işi, konkret sertifikat üçün qorunan deploy hook, cütün təhlükəsiz əvəzlənməsi və `bash infra/staging/ops.sh reload-tls` lazımdır. Müddət və yeniləmə xətası üçün müstəqil xəbərdarlıq qoyun.
- **Ehtiyat:** provayder snapshot-u faydalıdır, amma ayrıca hostda şifrəli PG + Redis arxivini əvəz etmir. [Gündəlik plan](GO_LIVE.md): 02:17 UTC, ən azı 14 gün, miqrasiyadan əvvəl də nüsxə. Kənarda bərpa təsdiqsiz silməyin; gecikmə olduqda yer tələbi artır. Snapshot-u yazılar dayandırılarkən götürün: PG və Redis bir atomik əməliyyat deyil. 26 saat nüsxəsiz qalma, disk, RAM, CPU steal, növbənin yaşı və uğursuz işlər üçün siqnal; [health](MONITORING.md) hər dəqiqə, 10 saniyə timeout, üç ardıcıl uğursuzluqda xəbərdarlıq. Worker heartbeat 120 saniyədir, gecikməni ölçmür.

### Təklifləri necə müqayisə etməli

1. Bakıdan iki mobil şəbəkə və Wi-Fi ilə sınaq IP-lərinə gecikmə, paket itkisi və axşam p95-ni müqayisə edin; region və məlumatların saxlanma yeri uyğun olsun. Coğrafi yaxınlıq təkbaşına kifayət etmir.
2. Saatlıq sınaq və ya aylıq ödəniş, sabit CPU payı, NVMe IOPS, daxil olan IPv4 və çıxış trafiki, aşım, snapshot, kənar ehtiyat və eyni IP-ni saxlayaraq RAM/CPU artırma xərclərini birlikdə soruşun.
3. Açarla SSH, ayrıca şəbəkə firewall-u, bərpa konsolu, şifrəli disk və yoxlanmış bərpa qaydası tələb edin. Müqavilədən əvvəl büdcə, operator, ehtiyatın saxlanma müddəti və məqbul məlumat itkisi/bərpa vaxtı razılaşdırılmalıdır.

**AI üçün giriş:** sahib açarı öz təhlükəsiz cihazında yaradır. Serverə yalnız ayrıca, qısamüddətli açıq SSH açarı qoyulur. Şəxsi açar lokal agentdə və ya idarə olunan sirr anbarında qalır; parol, şəxsi açar və .env nə söhbətdə, nə Git-də olur. Host açarının izini provayder konsolundan tutuşdurun. Ayrı qeyri-root istifadəçiyə yalnız məhdud oxuma və əvvəlcədən nəzərdən keçirilmiş əmrlər verin; mənbə IP-si, müddət və məcburi əmrlə məhdudlaşdırın. Agent forwarding, tunel, sərbəst sudo və docker qrupu verməyin (Docker root səviyyəsidir). Operator deploy-u ayrıca təsdiqləyib icra edir; əməliyyatları sirləri çıxarmadan qeyd edin və işi bitirəndə girişi ləğv edin. Mobil Android imza açarını SSH üçün işlətməyin.

## Ölçmə nəticələri

| 200 VU × 3, təzə baza | HTTP/s | HTTP p95 | Ssenari p95 | Pik RAM / CPU | HTTP / ssenari xətası |
|---|---:|---:|---:|---:|---:|
| A · `restoloadaa4a7e7117f7a851` | 151,02 | 2 186,10 ms | 5 620,50 ms | 398,15 MB / 2 383,19% | 0 / 0 |
| B · `restoloaddf96350baa26cbd2` · son | 192,66 | 2 054,53 ms | 5 197,30 ms | 399,79 MB / 2 263,93% | 0 / 0 |

Hər birində 600 ssenari, 1 800 HTTP, 200 müştəri, 5 restoran, 30 masa, 600 yaradılmış sifariş, 0 ödəniş. B: siyahı/menyu/sifariş p95 müvafiq olaraq 1 916,65 / 1 989,22 / 2 137,05 ms. A-da 6 tam yük ölçməsi, B-də 5. Ölçmə alətinin son düzəlişlərindən sonra B sınağı keçirildi. Hər ikisi [P14](../verification/P14_PRELAUNCH.md)-ün tarixi HTTP p95 nəticəsindən (1 071–1 095 ms) yavaşdır. Eyni anda monitor, worker və ölçmə də işləyir. Fərqi tək bir səbəbə bağlamaq olmaz. **200 VU-da 1,5 s hədəfi ödənmədi**; xəta olmaması kifayət deyil.

### Reverb və disk · son sınaq

WS testini k6-dan sonra ayrıca keçirdik. nginx üzərindən TLS, HTTP 101, WebSocket qəbul cavabı və Pusher bağlantı hadisəsi yoxlandı. Reverb-in hər səviyyədə 3 ölçməsinin orta/pik RAM-ı: **0 bağlantı 34,60/34,77 MB; 20 bağlantı 36,69/37,35 MB; 200 bağlantı 40,63/40,87 MB**. Orta artım 2,09 və 6,04 MB-dır. Müştərilər monitor konteynerində idi; cəmi server artımı deyil. Özəl kanala abunə, mesaj axını və uzunmüddətli bağlantılar **yoxlanmadı**.

| Ölçü | İlkin məlumatlarla, B | 600 sifarişdən sonra, B | Fərq, B |
|---|---:|---:|---:|
| PostgreSQL · pg_database_size | 21 869 027 | 22 311 395 | +442 368 |
| PGDATA · du, WAL daxil | 115 195 904 | 115 638 272 | +442 368 |
| Redis · used_memory (RAM) | 1 416 384 | 1 581 440 | +165 056 |
| Redis · /data, AOF daxil | 28 672 | 376 832 | +348 160 |
| Beş PHP log qovluğu, du | 20 480 | 20 480 | 0 |
| Docker log axını, fiziki fayl deyil | 7 561 | 7 561 | 0 |

B = bayt. PG bazası PGDATA daxilindədir, cəmləməyin. Redis DB0: 0 → 0, DB1: 3 → 409 açar, yaddaş zirvəsi 2 463 352 B; TTL səbəbindən xətti artım fərz etməyin. Siqnal qovluğu 4 096 B olaraq qaldı.

- **Image-lər:** PostGIS 852 825 165 B + bir ortaq PHP 787 675 538 B + Redis 167 298 282 B + nginx 101 198 940 B = 1 908 997 925 B (Docker inspect, dörd unikal image ID). 51 qatın 3-ü təkrarlanır. Fiziki diskdə paylaşılmış qatlar çıxıldıqdan sonrakı dəqiq həcm və Resto-ya aid ayrıca build keşi **yoxlanmadı**. k6 server image-i deyil.
- **Arxiv:** [backup.sh](../../infra/staging/backup.sh) yalnız sınaq bazasının adı ilə: PG dump 135 224 B + Redis RDB 31 667 B + manifest 156 B + boş COMPLETE = **167 047 B**. PG siyahısı, RDB və SHA-256 yoxlandı. Bu arxivdən bərpa **yoxlanmadı**; aşağıdakı ayrı məşqdə PG bərpası keçdi. Redis replay və kənar arxivdən bərpa **yoxlanmadı**.

### Pilot ölçüsündə CPU müqayisəsi

Eyni 8 xidmət iki ayrı təzə bazada **ortaq** CPU dəstinə bağlandı. Hər xidmətə ayrıca 2 və ya 4 CPU verilmədi. 20 k6 istifadəçisi × 3 ssenari, 180 HTTP, 60 sifariş, 20 fərqli müştəri və 0 ödəniş hər iki bazada təsdiqləndi. Hər iki xəta faizi 0. Bu, ayrıca qısa müqayisədir, 200 VU nəticəsini əvəz etmir.

| Xidmətlərin cpuset-i | HTTP p95 | Ssenari p95 | HTTP/s | k6 qəbul/göndəriş (B) |
|---|---:|---:|---:|---:|
| 0,2 | 813,47 ms | 1 807,20 ms | 42,84 | 822 094 / 71 170 |
| 0,2,4,6 | 371,37 ms | 1 003,25 ms | 91,94 | 822 193 / 71 170 |

WSL2-nin göstərdiyi müxtəlif nüvə ID-ləri; k6 ayrıca 8,10,12,14-də, RAM limiti olmadan. Bu lokal sınaqda 4 CPU ilə HTTP p95 54% aşağı idi. Bir gedişdə k6 təxminən 13,7 kB qəbul etdi; şəkil, real istifadə müddəti, monitor, build və off-site trafikini bununla aylıq hesablamaq olmaz. Hər variant yalnız bir dəfə, bir neçə saniyəlik sınaqdır. Hər iki məhdudiyyətdə 200 VU **yoxlanmadı**.

Əlavə sınağın əmrləri (Git Bash, repo ilə yanaşı verilən ölçmə arxivindəki `vps_pilot_case.py` ilə, yalnız eyni CPU topologiyasında):

~~~bash
export MSYS_NO_PATHCONV=1
export PYTHONPATH="$(cygpath -aw Resto.az/infra/load)"
for n in 2 4; do uv run --offline --no-project python -B vps_pilot_case.py "$n"; done
~~~

Yalnız müvəqqəti `journey.js` nüsxəsində 200 → 20 VU, 600/1 800 → 60/180 say şərtləri və summary üçün `data_received`, `data_sent` əlavə edildi. Compose əlavə faylında xidmətlərə yuxarıdakı cpuset, k6-ya ayrıca cpuset və nüsxə read-only verildi. Seed yenə 200 sintetik müştəridir. Repodakı ssenari toxunulmazdır. Nəticələr: `restoloada32df4740ab7a05b` və `restoload4e5d72815f2e10c1`.

## Ölçməni təkrarlamaq

2026-12-27 UTC. [P14](../verification/P14_PRELAUNCH.md) / [yük ssenarisi](../load-test.md) və [açıq məsələlər](../handoff/OPEN_ISSUES.md) əsasında, develop `ef68b6e`, son ölçmə skripti `6682229`. Windows/Git Bash, WSL2 x86-64, Docker Desktop Engine 29.9.2, overlayfs, cgroup v2, Compose 5.6.1, Python 3.14.5. Docker 32 məntiqi CPU və 16 327 561 216 B (15,21 GiB) görür. Başqa konteynerlərin resursları cəmə daxil deyil, lakin eyni hostun gücünü paylaşırlar. İki FPM replikası (hər biri dinamik, 2–12 proses) bir hostun sıradan çıxmasına qarşı müdafiə deyil.

Repo kökündə, etibarlı lokal Docker, Git Bash/OpenSSL və keşdə olan image-lərlə. Əvvəlcə `--rehearse`, **bitdikdən sonra** ayrı layihədə `--run`. Real serverə və ya daimi bazaya yönəltməyin.

~~~bash
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'
export PYTHON="$(uv run --no-project python -c 'import sys;print(sys.executable)' | tr -d '\r')"
docker info --format '{{.OSType}} {{.Architecture}} {{.Driver}} {{.CgroupVersion}} {{.LoggingDriver}} {{.NCPU}} {{.MemTotal}}'
bash infra/staging/deploy.sh --rehearse
uv --offline run --no-project python -IB infra/load/measure.py --run
~~~

[measure.py](../../infra/load/measure.py) [run.py](../../infra/load/run.py) sınağını çağırır. Tam arqumentlər skriptdədir. `infra/docker-compose.prod.yml` + `infra/load/isolate.yml` + müvəqqəti override: worker eyni təsadüfi bazada, monitor daxili şəbəkədə, hər ikisi test CA-sı ilə. Kənara port açılmır. API və Reverb konteyner logları P14 yük rejimində bağlıdır. Etibar yalnız daxili `load.test` üçündür. 20 miqrasiya, ayrıca seed, k6 üçün dəyişməz [journey.js](../../infra/load/journey.js): siyahı → menyu → sifariş. SQL ilə sifariş, istifadəçi və sətir məbləğləri tutuşdurulur; ödəniş edilmir. Resursları yalnız sınaq layihəsindən silir. JSONL-in müvəqqəti yolu stdout-da verilir; uğur üçün son `passed` və təmizləmə sahələrini yoxlayın.

Hər sınaqda vasitənin işlətdiyi əsas ölçülər (ID-ləri yalnız həmin layihənin etiketindən götürür; xam log, mühit və ya fixture çap etmir):

~~~bash
docker stats --no-stream --format '{{.ID}} {{.CPUPerc}} {{.MemUsage}}' $ids
docker image inspect --format '{{.Size}} {{json .RootFS.Layers}}' "$image_id"
docker exec "$db" psql -X -U resto_owner -d "$project" -Atc 'SELECT pg_database_size(current_database())'
docker exec "$redis" redis-cli --raw INFO memory
docker exec "$redis" redis-cli --raw MEMORY STATS
docker exec "$redis" redis-cli --raw -n 1 DBSIZE
docker exec "$db" du -sk /var/lib/postgresql/data
docker exec "$redis" du -sk /data
docker exec "$api" du -sk /app/storage/logs
~~~

İlk qaralama 1 800 HTTP sorğusundan sonra Git Bash manifestindəki ikili fayl işarəsini (` *`) tanımadı. SHA-256 yoxlaması hər iki standart ayırıcı üçün düzəldildi; həmin cəhd yekun nəticə sayılmır. Hesabatda yalnız uğurlu sınaqların nəticələri verilir.

### Ayrı P14 məşqi və disk qeydləri

Yük sınağından əvvəl, k6 olmadan keçirilmiş dəyişdirilməmiş [P14 məşqi](../verification/P14_PRELAUNCH.md): `restodrillb863fa7266a61569bafc`. Buradakı saylar **yuxarıdakı yük sınağının məlumatları ilə toplanmır**. Lokal etibar və HTTPS, nginx, iki API, worker, Reverb, monitor, PG və Redis işlək oldu. 20 miqrasiya, idxal, 7 masanın özəl PDF-i, monitor siqnalı, worker/Reverb restartı, izolə edilmiş bərpa (2 sətir, 3 500 qəpik), 5 saxlama yoxlaması, pozulmuş arxivin rəddi və təmizləmə keçdi. İstehsal PHP image-i `docker image inspect ... --format '{{.Size}}'` ilə 787 675 543 bayt; eyni image-i beş konteyner üçün beş dəfə saymaq olmaz.

| Arxiv (P14) | PG dump, B | Redis RDB, B | SHA256SUMS, B | Faylların cəmi, B | Git Bash du -s -B1, B |
|---|---:|---:|---:|---:|---:|
| Miqrasiyadan əvvəl | 5 840 | 172 | 156 | 6 168 | 14 336 |
| Gündəlik, sintetik restoranla | 107 159 | 539 | 156 | 107 854 | 116 736 |

Hər iki manifest tutuşdu. Git Bash-in qovluq üçün bildirdiyi həcm fayl uzunluqlarından fərqlənir; bu, gələcək VPS-də blok bölgüsü deyil. Məşqin 09:12 UTC kəsiyində `local` log driver-i üçün 8 konteynerdən oxunan stdout/stderr ölçüsü 9 027 B idi (gateway 3 131; API-lər 317 + 317; Redis 1 540; DB 3 722; qalanları 0). Log məzmunu çıxarılmadı. Bu, işə düşəndən həmin kəsiyə qədər görünən baytlardır; Docker rotasiyası, sıxılması, metadatası və əvvəlki konteynerlər daxil deyil. Docker Desktop VM-də driver-in fiziki fayl həcmi **yoxlanmadı**; VM diskini və başqa servislərin loglarını montaj etmədik. FPM və nginx access logları söndürülüb.

Məşqin **öz** təsadüfi layihə adını və müvəqqəti yolunu seçərək ikinci terminalda, xidmətlər işləyərkən və arxivlər üçün COMPLETE yarandıqdan sonra (proses sonda onları silir). İdentifikatorları başqa layihə ilə əvəz etməyin:

~~~bash
set -eo pipefail
p=restodrillb863fa7266a61569bafc
d=/tmp/resto-drill-u1y7u1ed
ids=$(docker ps --filter "label=com.docker.compose.project=$p" -q)
test "$(echo "$ids" | wc -l)" -eq 8 || exit 1
docker image inspect "resto-drill:$p" --format '{{.Size}}'
docker stats --no-stream --format '{{.Name}} {{.MemUsage}} {{.CPUPerc}}' $ids
docker inspect -f '{{.Name}} {{.HostConfig.LogConfig.Type}} {{.State.Status}}' $ids
for id in $ids; do
  name=$(docker inspect -f '{{index .Config.Labels "com.docker.compose.service"}}' "$id")
  bytes=$(docker logs "$id" 2>&1 | wc -c); echo "$name $bytes"
done
for phase in before daily; do
  test -f "$d"/$phase/*/COMPLETE || exit 1
  du -s -B1 "$d/$phase"
  wc -c "$d/$phase"/*/{database.dump,redis.rdb,SHA256SUMS}
  (cd "$d/$phase"/* && sha256sum --check --status SHA256SUMS)
done
~~~
