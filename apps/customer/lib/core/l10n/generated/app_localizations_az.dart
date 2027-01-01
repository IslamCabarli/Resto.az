// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Azerbaijani (`az`).
class AppLocalizationsAz extends AppLocalizations {
  AppLocalizationsAz([String locale = 'az']) : super(locale);

  @override
  String get appName => 'Resto';

  @override
  String get welcomeTitle => 'Bakının dadını kəşf et';

  @override
  String get welcomeBody =>
      'Restoran tap, masanın QR kodunu oxut və rahat sifariş et.';

  @override
  String get language => 'Dil';

  @override
  String get signIn => 'Daxil ol';

  @override
  String get guestNotice => 'Restoranlara baxmaq üçün giriş lazım deyil.';

  @override
  String get profile => 'Profil';

  @override
  String get verifyCode => 'Kodu təsdiqlə';

  @override
  String get restaurant => 'Restoran';

  @override
  String get menu => 'Menyu';

  @override
  String get scanTable => 'Masa QR kodunu oxut';

  @override
  String get scanGuide => 'Kameranı masadakı QR koda yönəldin.';

  @override
  String get scanDenied =>
      'Kameraya icazə verilməyib. Tətbiqin ayarlarında kamera icazəsini aktiv edib yenidən cəhd edin.';

  @override
  String get scanCameraError => 'Kamera əlçatan deyil. Yenidən cəhd edin.';

  @override
  String get scanInvalid =>
      'Masa tapılmadı. Masadakı Resto QR kodunu yenidən oxudun.';

  @override
  String get scanChecking => 'Masa yoxlanılır…';

  @override
  String get scanManual => 'Test üçün kod daxil et';

  @override
  String get scanSubmit => 'Masanı yoxla';

  @override
  String get scanAgain => 'Kameraya qayıt';

  @override
  String get cart => 'Səbət';

  @override
  String get menuEmpty => 'Menyuda hələ yemək yoxdur.';

  @override
  String get categoryEmpty => 'Bu bölmədə hələ yemək yoxdur.';

  @override
  String get dishUnavailable => 'Hazırda yoxdur';

  @override
  String get cartEmpty => 'Səbətiniz boşdur.';

  @override
  String get dishNote => 'Yemək üçün qeyd';

  @override
  String get dishNoteHint => 'Məsələn: soğansız';

  @override
  String get cartSubtotal => 'Ara cəm';

  @override
  String get cartDiscount => 'Endirim';

  @override
  String get cartEstimate => 'Təxmini yekun';

  @override
  String get previewNotice => 'Yekun qiymət sifariş yaradılarkən hesablanır.';

  @override
  String get changeCart => 'Səbət təmizlənsin?';

  @override
  String get changeCartBody =>
      'Səbət başqa restorana və ya masaya aiddir. Davam etsəniz, əvvəlki yeməklər və qeydlər silinəcək.';

  @override
  String get keepCart => 'Səbəti saxla';

  @override
  String get replaceCart => 'Təmizlə və davam et';

  @override
  String get unboundCart => 'Masa seçilməyib';

  @override
  String tableNumber(int number) {
    return 'Masa $number';
  }

  @override
  String cartCount(int count) {
    return 'Səbət ($count)';
  }

  @override
  String increaseDish(String dish) {
    return 'Əlavə et: $dish';
  }

  @override
  String decreaseDish(String dish) {
    return 'Birini çıxar: $dish';
  }

  @override
  String restaurantNumber(int id) {
    return 'Restoran №$id';
  }

  @override
  String get payment => 'Ödəniş';

  @override
  String get orderStatus => 'Sifarişin vəziyyəti';

  @override
  String get walletUnavailable => 'Hazırda mobil cüzdanla ödəniş mümkün deyil.';

  @override
  String get simulationInfo => 'Sınaq rejimi. Hesabınızdan pul çıxılmayacaq.';

  @override
  String get simulatePayment => 'Ödənişi sınaqdan keçir';

  @override
  String get paymentSending => 'Sorğu göndərilir…';

  @override
  String get paymentPending => 'Ödənişin təsdiqini gözləyirik.';

  @override
  String get loyaltyError => 'Kupon sayğacını yükləmək mümkün olmadı.';

  @override
  String get profileName => 'Adınız';

  @override
  String get profileEdit => 'Adı dəyiş';

  @override
  String get profileSave => 'Yadda saxla';

  @override
  String get profileVisibility => 'Adınız yazdığınız rəylərdə görünəcək.';

  @override
  String get orderHistory => 'Sifarişlərim';

  @override
  String get historyEmpty => 'Hələ sifarişiniz yoxdur.';

  @override
  String get pagePrevious => 'Əvvəlki səhifə';

  @override
  String get pageNext => 'Növbəti səhifə';

  @override
  String pageNumber(int page) {
    return 'Səhifə $page';
  }

  @override
  String get loyaltyTitle => 'Kupona doğru';

  @override
  String get loyaltyMinimum => 'Minimum sifariş məbləği';

  @override
  String get reviewWrite => 'Rəy yaz';

  @override
  String get reviewPrompt => 'Restoranı qiymətləndirin';

  @override
  String get reviewOptional => 'Şərh (istəyə görə)';

  @override
  String get reviewPublic => 'Rəyiniz restoranda adınızla açıq paylaşılacaq.';

  @override
  String get reviewSend => 'Rəyi paylaş';

  @override
  String get reviewPosted => 'Rəyiniz paylaşıldı.';

  @override
  String get reviewDenied =>
      'Bu sifariş üçün rəy qəbul edilmədi. Artıq rəy yazmış ola bilərsiniz.';

  @override
  String reviewStars(int stars) {
    return '5 üzərindən $stars bal';
  }

  @override
  String get reviewView => 'Restorana bax';

  @override
  String get checkout => 'Sifarişi yoxla';

  @override
  String get placeOrder => 'Sifarişi təsdiqlə';

  @override
  String get checkoutSignIn => 'Sifariş vermək üçün daxil olun.';

  @override
  String get couponLabel => 'Kupon';

  @override
  String get couponEmpty => 'Aktiv kupon yoxdur.';

  @override
  String get couponNone => 'Kuponsuz';

  @override
  String couponNumber(int id) {
    return 'Kupon №$id';
  }

  @override
  String get orderTotal => 'Yekun';

  @override
  String orderNumber(int id) {
    return 'Sifariş №$id';
  }

  @override
  String get orderCreated => 'Sifariş yaradıldı';

  @override
  String get orderPaid => 'Ödənildi';

  @override
  String get orderAccepted => 'Qəbul edildi';

  @override
  String get orderPreparing => 'Hazırlanır';

  @override
  String get orderReady => 'Hazırdır';

  @override
  String get orderServed => 'Təqdim edildi';

  @override
  String get orderCancelled => 'Ləğv edildi';

  @override
  String get cancelOrder => 'Sifarişi ləğv et';

  @override
  String get cancelOrderConfirm =>
      'Sifariş ləğv edilsin? İstifadə edilmiş kupon qaytarılmayacaq.';

  @override
  String get keepOrder => 'Sifarişi saxla';

  @override
  String get cancelOrderBlocked =>
      'Ödəniş və ya sifariş statusuna görə ləğv mümkün olmadı.';

  @override
  String get cancelOrderUnknown =>
      'Ləğv təsdiqlənmədi. Sifarişin vəziyyətini yeniləyin.';

  @override
  String get cancelNotRefund =>
      'Ləğv pulun qaytarıldığını bildirmir. Ödəniş etmisinizsə, restoranla əlaqə saxlayın.';

  @override
  String get retryCheckout => 'Eyni sifarişi yenidən göndər';

  @override
  String get retryCheckoutHint =>
      'Cavab alınmadı. Eyni sifarişi yenidən göndərə və ya sifarişlərinizə baxa bilərsiniz. Səbəti dəyişsəniz, bu, yeni sifariş sayılacaq.';

  @override
  String get orderRefunded => 'Ödəniş geri qaytarıldı';

  @override
  String get orderUnavailable => 'Sifariş tapılmadı.';

  @override
  String get orderUncertain =>
      'Sifarişin yaradıldığını təsdiqləyə bilmədik. Təkrar sifariş verməzdən əvvəl restoranla dəqiqləşdirin.';

  @override
  String get cartItemGone =>
      'Səbətdəki məhsullardan biri artıq yoxdur. Menyunu yeniləyin. Səbətiniz saxlanıldı.';

  @override
  String get orderRejected => 'Yeməkləri, masanı və kuponu yenidən yoxlayın.';

  @override
  String get orderRefreshError => 'Status yenilənmədi. Son məlumat göstərilir.';

  @override
  String get cartBack => 'Səbətə qayıt';

  @override
  String get comingSoon => 'Bu bölmə növbəti mərhələdə hazırlanacaq.';

  @override
  String get pageNotFound => 'Səhifə tapılmadı';

  @override
  String get errorGeneric => 'Nəsə alınmadı. Yenidən cəhd edin.';

  @override
  String get errorNetwork =>
      'İnternet bağlantısını yoxlayıb yenidən cəhd edin.';

  @override
  String get errorStorage => 'Cihazda məlumat saxlanılmadı. Yenidən cəhd edin.';

  @override
  String get errorSession => 'Sessiya bitib. Yenidən daxil olun.';

  @override
  String get errorRateLimit =>
      'Çox cəhd etdiniz. Bir az sonra yenidən yoxlayın.';

  @override
  String get errorValidation => 'Daxil etdiyiniz məlumatı yoxlayın.';

  @override
  String get privacyPolicy => 'Məxfilik siyasəti';

  @override
  String get termsOfUse => 'İstifadə şərtləri';

  @override
  String get phoneTitle => 'Telefon nömrəniz';

  @override
  String get phoneBody => 'Giriş üçün sizə SMS təsdiq kodu göndərəcəyik.';

  @override
  String get phoneLabel => 'Telefon nömrəsi';

  @override
  String get phoneInvalid => '9 rəqəmli Azərbaycan nömrəsi daxil edin.';

  @override
  String get sendCode => 'Kod göndər';

  @override
  String get continueGuest => 'Qonaq kimi davam et';

  @override
  String get pleaseWait => 'Gözləyin…';

  @override
  String get otpTitle => 'SMS kodunu daxil edin';

  @override
  String codeSentTo(String phone) {
    return 'Kod $phone nömrəsinə göndərildi.';
  }

  @override
  String get codeLabel => '6 rəqəmli kod';

  @override
  String get codeInvalid => '6 rəqəmli kod daxil edin.';

  @override
  String resendIn(int seconds) {
    return 'Yenidən göndər: $seconds san.';
  }

  @override
  String get resendCode => 'Kodu yenidən göndər';

  @override
  String get changePhone => 'Nömrəni dəyiş';

  @override
  String get retry => 'Yenidən cəhd et';

  @override
  String get deleteAccount => 'Hesabı sil';

  @override
  String get deleteAccountTitle => 'Hesab silinsin?';

  @override
  String get deleteAccountInfo =>
      'Bu əməliyyatı geri qaytarmaq olmur. Telefon nömrəniz, adınız, rəy mətnləri və sifariş qeydləriniz silinəcək. Bütün cihazlarda sessiyalar bağlanacaq. Bal və maliyyə qeydləri saxlanılacaq. Yenidən girişdə əvvəlki tarixçə və kuponlar əlçatan olmayacaq.';

  @override
  String get keepAccount => 'Hesabı saxla';

  @override
  String get accountDeleted => 'Hesab silindi.';

  @override
  String get deleteAccountPending =>
      'Ödənişin və ya xidmətin tamamlanmasını gözləyin.';

  @override
  String get logout => 'Çıxış';

  @override
  String get guestName => 'Qonaq';

  @override
  String get backHome => 'Ana səhifə';

  @override
  String get languageAz => 'Azərbaycan dili';

  @override
  String get languageEn => 'English';

  @override
  String get languageRu => 'Русский';

  @override
  String get phoneHint => '50 123 45 67';

  @override
  String get restaurantPhoto => 'Restoran şəkli';

  @override
  String restaurantRating(String rating) {
    return '★ $rating';
  }

  @override
  String reviewCount(int count) {
    return '$count rəy';
  }

  @override
  String distanceMeters(int meters) {
    return '$meters m';
  }

  @override
  String get priceUnavailable => 'Büdcə məlumatı yoxdur';

  @override
  String perPerson(String price) {
    return 'Adambaşı ~$price';
  }

  @override
  String get hasDiscount => 'Endirim var';

  @override
  String get filters => 'Filtrlər';

  @override
  String get close => 'Bağla';

  @override
  String get budgetPerPerson => 'Adambaşı büdcə (AZN)';

  @override
  String get budgetMin => 'Minimum';

  @override
  String get budgetMax => 'Maksimum';

  @override
  String get budgetInvalid => 'Düzgün məbləğ yazın (məsələn, 20,50).';

  @override
  String get budgetRangeInvalid => 'Minimum maksimumdan böyük ola bilməz.';

  @override
  String get cuisine => 'Mətbəx';

  @override
  String get allCuisines => 'Hamısı';

  @override
  String get cuisineAzerbaijani => 'Azərbaycan';

  @override
  String get cuisineDemoAzerbaijani => 'Azərbaycan (demo)';

  @override
  String get cuisineGrill => 'Qril';

  @override
  String get discountsOnly => 'Yalnız endirimli';

  @override
  String get sortBy => 'Sıralama';

  @override
  String get sortRating => 'Reytinqə görə';

  @override
  String get sortPriceAsc => 'Ucuzdan bahaya';

  @override
  String get sortPriceDesc => 'Bahadan ucuza';

  @override
  String get sortDistance => 'Məsafəyə görə';

  @override
  String get applyFilters => 'Tətbiq et';

  @override
  String get resetFilters => 'Filtrləri sıfırla';

  @override
  String get searchRestaurants => 'Restoran və ya yemək axtar';

  @override
  String get clearSearch => 'Axtarışı təmizlə';

  @override
  String get nearMe => 'Yaxınımda';

  @override
  String get locationEnabled => 'Məkan aktivdir · söndür';

  @override
  String get filtersActive => 'Filtrlər aktivdir';

  @override
  String get locationDisabled =>
      'Məkan xidməti sönülüdür. İstəsəniz cihaz ayarlarından aktiv edin.';

  @override
  String get locationDenied =>
      'Məkan icazəsi verilmədi. Restoranlara yenə baxa bilərsiniz.';

  @override
  String get locationDeniedForever =>
      'Məkan icazəsini cihazın tətbiq ayarlarından aça bilərsiniz. Baxış açıqdır.';

  @override
  String get locationUnavailable =>
      'Məkan tapılmadı. Yenidən cəhd edin və ya məkansız davam edin.';

  @override
  String get locationOptional =>
      'Məkan paylaşımı istəyə bağlıdır; yalnız yaxınlıqdakı restoranları tapmaq üçündür.';

  @override
  String get loadingRestaurants => 'Restoranlar yüklənir';

  @override
  String get noRestaurants =>
      'Uyğun restoran tapılmadı. Axtarışı və filtrləri dəyişin.';

  @override
  String get resetSearch => 'Axtarışı sıfırla';

  @override
  String restaurantsFound(int count) {
    return '$count restoran';
  }

  @override
  String get loadMore => 'Daha çox göstər';

  @override
  String get endOfResults => 'Bütün nəticələr göstərildi';

  @override
  String get loadingRestaurant => 'Restoran yüklənir';

  @override
  String get restaurantNotFound => 'Restoran tapılmadı.';

  @override
  String get address => 'Ünvan';

  @override
  String get addressUnavailable => 'Ünvan göstərilməyib.';

  @override
  String get phoneUnavailable => 'Telefon göstərilməyib.';

  @override
  String get callRestaurant => 'Zəng et';

  @override
  String get directions => 'Yol tap';

  @override
  String get googleMaps => 'Google Maps';

  @override
  String get waze => 'Waze';

  @override
  String get coordinatesUnavailable => 'Xəritə üçün koordinatlar yoxdur.';

  @override
  String get viewMenu => 'Menyuya bax';

  @override
  String get recentReviews => 'Son rəylər';

  @override
  String get loadingReviews => 'Rəylər yüklənir';

  @override
  String get retryReviews => 'Rəyləri yenilə';

  @override
  String get noReviews => 'Hələ rəy yoxdur.';

  @override
  String get linkUnavailable =>
      'Keçid açılmadı. Uyğun tətbiq və ya brauzer quraşdırıldığını yoxlayın.';
}
