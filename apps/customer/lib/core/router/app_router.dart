import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/shell/presentation/home_screen.dart';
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
        builder: (_, _) => PlaceholderScreen(title: (l) => l.signIn),
      ),
      GoRoute(
        path: '/otp',
        name: 'otp',
        builder: (_, _) => PlaceholderScreen(title: (l) => l.verifyCode),
      ),
      GoRoute(
        path: '/restaurants/:id',
        name: 'restaurant',
        builder: (_, _) => PlaceholderScreen(title: (l) => l.restaurant),
      ),
      GoRoute(
        path: '/restaurants/:id/menu',
        name: 'menu',
        builder: (_, _) => PlaceholderScreen(title: (l) => l.menu),
      ),
      GoRoute(
        path: '/cart',
        name: 'cart',
        builder: (_, _) => PlaceholderScreen(title: (l) => l.cart),
      ),
      GoRoute(
        path: '/payment',
        name: 'payment',
        builder: (_, _) => PlaceholderScreen(title: (l) => l.payment),
      ),
      GoRoute(
        path: '/orders/:id',
        name: 'order',
        builder: (_, _) => PlaceholderScreen(title: (l) => l.orderStatus),
      ),
      GoRoute(
        path: '/profile',
        name: 'profile',
        builder: (_, _) => PlaceholderScreen(title: (l) => l.profile),
      ),
    ],
    errorBuilder: (_, _) => PlaceholderScreen(title: (l) => l.pageNotFound),
  );
  ref.onDispose(router.dispose);
  return router;
});
