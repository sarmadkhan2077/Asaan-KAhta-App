import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../presentation/providers/auth_provider.dart';
import '../../presentation/screens/splash_screen.dart';
import '../../presentation/screens/login_screen.dart';
import '../../presentation/screens/register_screen.dart';
import '../../presentation/screens/forgot_password_screen.dart';
import '../../presentation/screens/dashboard/dashboard_screen.dart';
import '../../presentation/screens/customer_list_screen.dart';
import '../../presentation/screens/supplier_list_screen.dart';
import '../../presentation/screens/business_switcher_screen.dart';
import '../../presentation/screens/khata_screen.dart';
import '../../presentation/screens/cash_book_screen.dart';
import '../../presentation/screens/bank_accounts_screen.dart';
import '../../presentation/screens/inventory_screen.dart';
import '../../presentation/screens/sales_invoice_list_screen.dart';
import '../../presentation/screens/purchase_invoice_list_screen.dart';
import '../../presentation/screens/expense_list_screen.dart';
import '../../presentation/screens/reports_hub_screen.dart';
import '../../presentation/screens/notification_center_screen.dart';
import '../../presentation/screens/settings_screen.dart';

/// Central navigation graph for the whole app.
/// Using go_router (per SRS 1.11.6) instead of Navigator.push everywhere
/// gives us: named routes, deep-linking support, and — most importantly —
/// the `redirect` callback below, which is what actually ENFORCES
/// authentication (FR-AUTH-006): an unauthenticated user physically
/// cannot navigate to /dashboard even by typing the route.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: _AuthListenable(ref),
    redirect: (context, state) {
      final status = authState.status;
      final loggingIn = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/forgot-password';
      final onSplash = state.matchedLocation == '/splash';

      if (status == AuthStatus.initial) {
        return onSplash ? null : '/splash';
      }
      if (status == AuthStatus.unauthenticated) {
        return loggingIn ? null : '/login';
      }
      if (status == AuthStatus.authenticated) {
        return (loggingIn || onSplash) ? '/dashboard' : null;
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(
          path: '/forgot-password',
          builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
      GoRoute(path: '/customers', builder: (_, __) => const CustomerListScreen()),
      GoRoute(path: '/suppliers', builder: (_, __) => const SupplierListScreen()),
      GoRoute(path: '/businesses', builder: (_, __) => const BusinessSwitcherScreen()),
      GoRoute(path: '/khata', builder: (_, __) => const KhataScreen()),
      GoRoute(path: '/cashbook', builder: (_, __) => const CashBookScreen()),
      GoRoute(path: '/bankbook', builder: (_, __) => const BankAccountsScreen()),
      GoRoute(path: '/inventory', builder: (_, __) => const InventoryScreen()),
      GoRoute(path: '/sales', builder: (_, __) => const SalesInvoiceListScreen()),
      GoRoute(path: '/purchases', builder: (_, __) => const PurchaseInvoiceListScreen()),
    ],
  );
});

/// Bridges Riverpod's authProvider changes into go_router's
/// refreshListenable, so the router re-evaluates `redirect` every
/// time login/logout happens — without this, navigation would only
/// update on the NEXT manual route push.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable(Ref ref) {
    ref.listen(authProvider, (_, __) => notifyListeners());
  }
}