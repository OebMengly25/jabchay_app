import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/create_account_screen.dart';
import '../screens/auth/sign_in_screen.dart';
import '../screens/basket/basket_screen.dart';
import '../screens/checkout/checkout_screen.dart';
import '../screens/checkout/order_confirmed_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/order/order_history_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../widgets/scaffold_with_nav_bar.dart';

/// App navigation: 3 bottom tabs + pushed screens (no bottom bar).
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      // --- Bottom navigation shell: Home / Basket / Profile ---
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            ScaffoldWithNavBar(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/basket',
                builder: (context, state) => const BasketScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // --- Pushed screens ---
      GoRoute(
        path: '/checkout',
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/order-confirmed',
        builder: (context, state) => const OrderConfirmedScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => SignInScreen(
          from: state.uri.queryParameters['from'],
        ),
      ),
      GoRoute(
        path: '/create-account',
        builder: (context, state) => CreateAccountScreen(
          from: state.uri.queryParameters['from'],
        ),
      ),
      GoRoute(
        path: '/order-history',
        builder: (context, state) => const OrderHistoryScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  size: 42, color: AppColors.textSecondary),
              const SizedBox(height: 12),
              const Text('Page not found.'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('Back to home'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
});

/// Where to return after signing in / creating an account.
String homeFor(String? from) {
  switch (from) {
    case '/checkout':
      return '/checkout';
    case '/order-history':
      return '/order-history';
    default:
      return '/profile';
  }
}

/// Short back-button label for the pushed screens.
String backLabelFor(String? from) {
  switch (from) {
    case '/checkout':
      return 'Checkout';
    case '/order-history':
      return 'Orders';
    default:
      return 'Profile';
  }
}

/// True when the user is signed in right now.
bool isSignedIn(WidgetRef ref) =>
    ref.read(authProvider).value?.isSignedIn ?? false;
