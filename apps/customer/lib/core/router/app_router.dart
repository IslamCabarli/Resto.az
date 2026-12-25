import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/phone_screen.dart';
import '../../features/auth/presentation/otp_screen.dart';
import '../../features/auth/presentation/profile_screen.dart';
import '../../features/menu/presentation/menu_screen.dart';
import '../../features/menu/presentation/cart_screen.dart';
import '../../features/orders/presentation/checkout_screen.dart';
import '../../features/orders/presentation/order_screen.dart';
import '../../features/orders/presentation/history_screen.dart';
import '../../features/payments/presentation/payment_screen.dart';
import '../../features/qr/presentation/scan_screen.dart';
import '../../features/shell/presentation/home_screen.dart';
import '../../features/restaurants/presentation/restaurant_detail_screen.dart';
import '../../features/shell/presentation/placeholder_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        name: 'restaurants',
        builder: (_, _) => const HomeScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        name: 'phone',
        builder: (_, _) => const PhoneScreen(),
      ),
      GoRoute(path: '/otp', name: 'otp', builder: (_, _) => const OtpScreen()),
      GoRoute(
        path: '/restaurants/:id',
        name: 'restaurant',
        builder: (_, state) => RestaurantDetailScreen(
          id: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/restaurants/:id/menu',
        name: 'menu',
        builder: (_, state) =>
            MenuScreen(id: int.tryParse(state.pathParameters['id'] ?? '') ?? 0),
      ),
      GoRoute(
        path: '/scan',
        name: 'scan',
        builder: (_, state) => ScanScreen(
          link: state.extra is TableLink ? state.extra as TableLink : null,
        ),
      ),
      GoRoute(
        path: '/cart',
        name: 'cart',
        builder: (_, _) => const CartScreen(),
      ),
      GoRoute(
        path: '/checkout',
        name: 'checkout',
        builder: (_, _) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/payment',
        name: 'payment',
        builder: (_, state) => PaymentScreen(initial: state.extra),
      ),
      GoRoute(
        path: '/orders',
        name: 'history',
        builder: (_, _) => const HistoryScreen(),
      ),
      GoRoute(
        path: '/orders/:id',
        name: 'order',
        builder: (_, state) => OrderScreen(
          id: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
          initial: state.extra,
        ),
      ),
      GoRoute(
        path: '/profile',
        name: 'profile',
        builder: (_, _) => const ProfileScreen(),
      ),
    ],
    errorBuilder: (_, _) => PlaceholderScreen(title: (l) => l.pageNotFound),
  );
  ref.onDispose(router.dispose);
  return router;
});
