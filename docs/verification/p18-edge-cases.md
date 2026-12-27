# P18 · Sifarişin kənar halları · 26–27 dekabr 2026

Müqayisə üçün baza: P17 (#75, 33ab208d). Əlavə API müqaviləsi #76; backend #77 (fd942c8b). Eyni cəhd üçün UUID göndərən müştərini yalnız yeni sxem və backend ilə işlədin. Daimi bazaya miqrasiya tətbiq edilməyib.

| Hal | Əvvəlki nəticə | Yoxlanmış nəticə və düzəliş |
|---|---|---|
| Restoran ödənilmiş sifarişi ləğv edir | Müştəri cancelled görürdü, sandbox ödənişi succeeded, ilkin payout pending qalırdı. | **Mətn düzəldildi.** Müştəriyə ləğvin geri ödəniş demək olmadığı bildirilir. Ödəniş düyməsi gizlənir, status sorğusu dayanır. Maliyyə qaydası dəyişmədi: PG-də ödəniş və payout eyni qaldı, sandbox_refunds boşdur. |
| Müştəri ödənişsiz sifarişdən imtina edir | Əməliyyat yox idi. | **Əlavə edildi.** Sahibin created sifarişi üçün təsdiqdən sonra POST /orders/{orderId}/cancel. Ödəniş yoxdur və ya bütün cəhdlər failed → 200; pending/paid → 409; təkrar cancelled → 200, başqa hesab → 404. İstifadə edilmiş kupon geri verilmir, təsdiqdə göstərilir. |
| Ödəniş açılması ilə ləğv paralel gəlir | Müştəri ləğvi mümkün deyildi. | **Əlavə edildi.** İki PHP prosesi, PostgreSQL-də kilid gözləyən 2 sorğu: biri 200, digəri 409. Eyni anda həm ləğv, həm yeni ödəniş sessiyası yoxdur. |
| Sifariş cavabı itir, ekran yenidən açılır | Eyni ekranda iki toxunuş qorunurdu, çıxıb qayıtdıqda yeni açarsız POST mümkün idi. Köhnə API eyni UUID ilə 2 sifariş yaratdı. | **Düzəldildi.** Dəyişməmiş səbət və hesabda yalnız açıq təkrar əmri ilkin UUID və kuponla göndərilir. Şəbəkə xətası → geri/qayıt → 429 → uğurlu cavab sınağında 3 sorğu eyni açar və eyni məzmunla getdi. PG-də paralel 201+201, bir sifariş, bir xətt dəsti; fərqli məzmun 409. |
| Menyu, tarixçə və rəylər boşdur | Üçündə də ayrıca boş vəziyyət var idi. | **Dəyişmədi.** menu_cart_widget_test, reviews_profile_test və restaurant_detail_widget_test keçdi. Xətadan sonra yeniləmə də yoxlanıldı. |
| Etibarsız QR | Yanlış keçid sorğusuz rədd edilir. Naməlum masa 404 verir. | **Dəyişmədi.** table_qr_test və table_scan_widget_test: xəbərdarlıq, təkrar sınaq və əvvəlki səbətin qorunması. |
| Digər restoranın düzgün QR-ı | Masa dəyişikliyində təsdiq var idi. | **Sınaq genişləndi.** İki ayrı restoranla imtina ilk masa/səbəti saxladı, təsdiq səbəti təmizləyib yeni restoranı seçdi. Kamera yerinə nəzarətli skan hadisəsi verildi. |

## Sübut və sərhədlər

- Əvvəl: 117 mövcud Flutter sınağı və ayrıca 4 diaqnostik sınaq. Bunlardan biri 503-dən sonra ekrana qayıdıb iki açarsız POST göndərilməsini təsdiqlədi. Sonradan P17-nin dəyişməz Git arxivindəki 19 miqrasiyalı backend ayrıca PostgreSQL bazasında təkrar yoxlandı. Nəticə: 2 sifariş, müştəri ləğv marşrutu yox, restoran ləğvi ödənişi geri çevirmir.
- Sonra: 20 miqrasiyalı təcrid edilmiş PostgreSQL 16, iki PHP prosesi, eyni hesaba aid ayrı sessiyalar. Eyni UUID başqa istifadəçi üçün ayrıdır; dəyişən qiymət və işlənmiş kupon təkrarda sifarişi yenidən hesablatmır. Köhnə açarsız sətirlər miqrasiyadan sonra qalır. Boş rollback/reapply keçdi, açar olan bazada geri qaytarma rədd edildi. Müvəqqəti mühitlər silindi.
- Təkrar yoxlama: backend-də CustomerOrderTest, PaymentTest, StaffOrderTest, LoyaltyTest, TableResolveTest; müştəridə checkout_widget_test, cancel_order_test, table_scan_widget_test və yuxarıdakı boş vəziyyət sınaqları. Təsdiq ekranından çıxış, fon rejimi, ləng cavab, iki toxunuş və ödəniş gözləməsi də sınaqdan keçdi.
- Səbət və cəhd cihaz yaddaşına yazılmır. Proses bağlanarsa əvvəlcə **Sifarişlərim** bölməsini yoxlayın. Dəyişdirilmiş və ya yenidən yığılmış səbət yeni sifarişdir. Köhnə açarsız müştəri üçün təkrar yaratma zəmanəti yoxdur.
- Restoranın ləğvi və maliyyə geri ödənişi ayrıdır. Geri ödəniş lazımdırsa ləğvdən **əvvəl** [pilot proseduruna](../runbook/PILOT.md) baxın. Artıq ləğv olunmuş və ya ilişmiş ödənişi ayrıca araşdırın. Mətbəx heyətinə geri ödəniş səlahiyyəti verilmədi. Real pul, SMS və fiziki cihaz sınağı yoxdur.

Son mənbə: 5f9563830e994b32eaf4c8d946e88256b767b19d. 257 müştəri + 34 restoran + 9 ortaq Flutter testi, analiz, dil generatorları, 927 backend testi (13046 təsdiq), Pint, Composer yoxlaması və iki təzə audit, lokal stack, Node 26, Python 2 keçdi.
