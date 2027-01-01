// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Resto';

  @override
  String get welcomeTitle => 'Discover the taste of Baku';

  @override
  String get welcomeBody =>
      'Find a restaurant, scan your table QR code and order with ease.';

  @override
  String get language => 'Language';

  @override
  String get signIn => 'Sign in';

  @override
  String get guestNotice => 'Browse restaurants without signing in.';

  @override
  String get profile => 'Profile';

  @override
  String get verifyCode => 'Verify code';

  @override
  String get restaurant => 'Restaurant';

  @override
  String get menu => 'Menu';

  @override
  String get scanTable => 'Scan table QR';

  @override
  String get scanGuide => 'Point the camera at the QR code on your table.';

  @override
  String get scanDenied =>
      'Camera permission is off. Allow camera access in app settings and try again.';

  @override
  String get scanCameraError => 'Camera unavailable. Please try again.';

  @override
  String get scanInvalid =>
      'Table not found. Scan the Resto QR code on your table again.';

  @override
  String get scanChecking => 'Checking the table…';

  @override
  String get scanManual => 'Enter test token';

  @override
  String get scanSubmit => 'Check table';

  @override
  String get scanAgain => 'Back to camera';

  @override
  String get cart => 'Cart';

  @override
  String get menuEmpty => 'No dishes on the menu yet.';

  @override
  String get categoryEmpty => 'No dishes in this category yet.';

  @override
  String get dishUnavailable => 'Currently unavailable';

  @override
  String get cartEmpty => 'Your cart is empty.';

  @override
  String get dishNote => 'Note for the kitchen';

  @override
  String get dishNoteHint => 'For example: no onions';

  @override
  String get cartSubtotal => 'Subtotal';

  @override
  String get cartDiscount => 'Discount';

  @override
  String get cartEstimate => 'Estimated total';

  @override
  String get previewNotice =>
      'The final price is calculated when you place the order.';

  @override
  String get changeCart => 'Clear your cart?';

  @override
  String get changeCartBody =>
      'This cart is for another restaurant or table. Continuing will remove its dishes and notes.';

  @override
  String get keepCart => 'Keep cart';

  @override
  String get replaceCart => 'Clear and continue';

  @override
  String get unboundCart => 'No table selected';

  @override
  String tableNumber(int number) {
    return 'Table $number';
  }

  @override
  String cartCount(int count) {
    return 'Cart ($count)';
  }

  @override
  String increaseDish(String dish) {
    return 'Add one: $dish';
  }

  @override
  String decreaseDish(String dish) {
    return 'Remove one: $dish';
  }

  @override
  String restaurantNumber(int id) {
    return 'Restaurant #$id';
  }

  @override
  String get payment => 'Payment';

  @override
  String get orderStatus => 'Order status';

  @override
  String get walletUnavailable =>
      'Mobile wallet payments are not available yet.';

  @override
  String get simulationInfo => 'Test mode. No money will be charged.';

  @override
  String get simulatePayment => 'Simulate payment';

  @override
  String get paymentSending => 'Sending request…';

  @override
  String get paymentPending => 'Waiting for payment confirmation.';

  @override
  String get loyaltyError => 'Could not load coupon progress.';

  @override
  String get profileName => 'Your name';

  @override
  String get profileEdit => 'Edit name';

  @override
  String get profileSave => 'Save';

  @override
  String get profileVisibility => 'Your name will appear on your reviews.';

  @override
  String get orderHistory => 'My orders';

  @override
  String get historyEmpty => 'You haven’t placed an order yet.';

  @override
  String get pagePrevious => 'Previous page';

  @override
  String get pageNext => 'Next page';

  @override
  String pageNumber(int page) {
    return 'Page $page';
  }

  @override
  String get loyaltyTitle => 'Coupon progress';

  @override
  String get loyaltyMinimum => 'Minimum order amount';

  @override
  String get reviewWrite => 'Write a review';

  @override
  String get reviewPrompt => 'Rate the restaurant';

  @override
  String get reviewOptional => 'Comment (optional)';

  @override
  String get reviewPublic => 'Your review and display name will be public.';

  @override
  String get reviewSend => 'Publish review';

  @override
  String get reviewPosted => 'Review published.';

  @override
  String get reviewDenied =>
      'This order is not eligible or has already been reviewed.';

  @override
  String reviewStars(int stars) {
    return '$stars out of 5';
  }

  @override
  String get reviewView => 'View restaurant';

  @override
  String get checkout => 'Review order';

  @override
  String get placeOrder => 'Place order';

  @override
  String get checkoutSignIn => 'Sign in to place your order.';

  @override
  String get couponLabel => 'Coupon';

  @override
  String get couponEmpty => 'No active coupons.';

  @override
  String get couponNone => 'No coupon';

  @override
  String couponNumber(int id) {
    return 'Coupon #$id';
  }

  @override
  String get orderTotal => 'Total';

  @override
  String orderNumber(int id) {
    return 'Order #$id';
  }

  @override
  String get orderCreated => 'Order created';

  @override
  String get orderPaid => 'Paid';

  @override
  String get orderAccepted => 'Accepted';

  @override
  String get orderPreparing => 'Preparing';

  @override
  String get orderReady => 'Ready';

  @override
  String get orderServed => 'Served';

  @override
  String get orderCancelled => 'Cancelled';

  @override
  String get cancelOrder => 'Cancel order';

  @override
  String get cancelOrderConfirm =>
      'Cancel this order? Any coupon used will not be restored.';

  @override
  String get keepOrder => 'Keep order';

  @override
  String get cancelOrderBlocked =>
      'The payment or order status prevented cancellation.';

  @override
  String get cancelOrderUnknown =>
      'Cancellation is unconfirmed. Refresh the order status.';

  @override
  String get cancelNotRefund =>
      'Cancellation does not confirm a refund. If you paid, contact the restaurant.';

  @override
  String get retryCheckout => 'Retry the same order';

  @override
  String get retryCheckoutHint =>
      'No confirmation received. Retry the same order or check your orders. Changing the cart starts a new order.';

  @override
  String get orderRefunded => 'Refunded';

  @override
  String get orderUnavailable => 'Order not found.';

  @override
  String get orderUncertain =>
      'We couldn’t confirm whether the order was placed. Check with the restaurant before ordering again.';

  @override
  String get cartItemGone =>
      'An item is no longer available. Refresh the menu. Your cart is saved.';

  @override
  String get orderRejected => 'Check the dishes, table and coupon again.';

  @override
  String get orderRefreshError =>
      'Status could not be refreshed. Showing the last update.';

  @override
  String get cartBack => 'Back to cart';

  @override
  String get comingSoon => 'This section will be built in the next phase.';

  @override
  String get pageNotFound => 'Page not found';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNetwork => 'Check your internet connection and try again.';

  @override
  String get errorStorage =>
      'Could not save data on this device. Please try again.';

  @override
  String get errorSession => 'Your session expired. Please sign in again.';

  @override
  String get errorRateLimit => 'Too many attempts. Please try again later.';

  @override
  String get errorValidation => 'Check the information you entered.';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get termsOfUse => 'Terms of use';

  @override
  String get phoneTitle => 'Your phone number';

  @override
  String get phoneBody => 'We will send you a verification code by SMS.';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get phoneInvalid => 'Enter a 9-digit Azerbaijan phone number.';

  @override
  String get sendCode => 'Send code';

  @override
  String get continueGuest => 'Continue as guest';

  @override
  String get pleaseWait => 'Please wait…';

  @override
  String get otpTitle => 'Enter the SMS code';

  @override
  String codeSentTo(String phone) {
    return 'Code sent to $phone.';
  }

  @override
  String get codeLabel => '6-digit code';

  @override
  String get codeInvalid => 'Enter a 6-digit code.';

  @override
  String resendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get resendCode => 'Resend code';

  @override
  String get changePhone => 'Change number';

  @override
  String get retry => 'Try again';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountInfo =>
      'This cannot be undone. Your phone number, name, review text and order notes will be removed. All sessions will be revoked. Ratings and financial records are retained. A new account will not have your history or coupons.';

  @override
  String get keepAccount => 'Keep account';

  @override
  String get accountDeleted => 'Account deleted.';

  @override
  String get deleteAccountPending =>
      'Wait for pending payments or service to finish.';

  @override
  String get logout => 'Sign out';

  @override
  String get guestName => 'Guest';

  @override
  String get backHome => 'Home';

  @override
  String get languageAz => 'Azərbaycan dili';

  @override
  String get languageEn => 'English';

  @override
  String get languageRu => 'Русский';

  @override
  String get phoneHint => '50 123 45 67';

  @override
  String get restaurantPhoto => 'Restaurant photo';

  @override
  String restaurantRating(String rating) {
    return '★ $rating';
  }

  @override
  String reviewCount(int count) {
    return '$count reviews';
  }

  @override
  String distanceMeters(int meters) {
    return '$meters m';
  }

  @override
  String get priceUnavailable => 'Budget unavailable';

  @override
  String perPerson(String price) {
    return 'Per person ~$price';
  }

  @override
  String get hasDiscount => 'Offers available';

  @override
  String get filters => 'Filters';

  @override
  String get close => 'Close';

  @override
  String get budgetPerPerson => 'Budget per person (AZN)';

  @override
  String get budgetMin => 'Minimum';

  @override
  String get budgetMax => 'Maximum';

  @override
  String get budgetInvalid => 'Enter an amount, e.g. 20.50.';

  @override
  String get budgetRangeInvalid => 'Minimum cannot exceed maximum.';

  @override
  String get cuisine => 'Cuisine';

  @override
  String get allCuisines => 'All';

  @override
  String get cuisineAzerbaijani => 'Azerbaijani';

  @override
  String get cuisineDemoAzerbaijani => 'Azerbaijani (demo)';

  @override
  String get cuisineGrill => 'Grill';

  @override
  String get discountsOnly => 'Offers only';

  @override
  String get sortBy => 'Sort by';

  @override
  String get sortRating => 'Top rated';

  @override
  String get sortPriceAsc => 'Price: low to high';

  @override
  String get sortPriceDesc => 'Price: high to low';

  @override
  String get sortDistance => 'Distance';

  @override
  String get applyFilters => 'Apply filters';

  @override
  String get resetFilters => 'Reset filters';

  @override
  String get searchRestaurants => 'Search restaurants or dishes';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get nearMe => 'Near me';

  @override
  String get locationEnabled => 'Location on · turn off';

  @override
  String get filtersActive => 'Filters active';

  @override
  String get locationDisabled =>
      'Location services are off. You can enable them in device settings.';

  @override
  String get locationDenied =>
      'Location permission was denied. You can still browse restaurants.';

  @override
  String get locationDeniedForever =>
      'Enable location in the app’s device settings if you wish. Browsing is still available.';

  @override
  String get locationUnavailable =>
      'Location unavailable. Try again or continue without it.';

  @override
  String get locationOptional =>
      'Location sharing is optional and only used to find nearby restaurants.';

  @override
  String get loadingRestaurants => 'Loading restaurants';

  @override
  String get noRestaurants =>
      'No matching restaurants. Try changing your search or filters.';

  @override
  String get resetSearch => 'Reset search';

  @override
  String restaurantsFound(int count) {
    return '$count restaurants';
  }

  @override
  String get loadMore => 'Load more';

  @override
  String get endOfResults => 'All results shown';

  @override
  String get loadingRestaurant => 'Loading restaurant';

  @override
  String get restaurantNotFound => 'Restaurant not found.';

  @override
  String get address => 'Address';

  @override
  String get addressUnavailable => 'No address provided.';

  @override
  String get phoneUnavailable => 'No phone number provided.';

  @override
  String get callRestaurant => 'Call restaurant';

  @override
  String get directions => 'Get directions';

  @override
  String get googleMaps => 'Google Maps';

  @override
  String get waze => 'Waze';

  @override
  String get coordinatesUnavailable =>
      'Coordinates unavailable for directions.';

  @override
  String get viewMenu => 'View menu';

  @override
  String get recentReviews => 'Recent reviews';

  @override
  String get loadingReviews => 'Loading reviews';

  @override
  String get retryReviews => 'Retry reviews';

  @override
  String get noReviews => 'No reviews yet.';

  @override
  String get linkUnavailable =>
      'Unable to open the link. Check that a compatible app or browser is installed.';
}
