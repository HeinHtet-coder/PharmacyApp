import 'package:go_router/go_router.dart';


// Screens
import '../screens/dashboard_screen.dart';
import '../screens/category_list_screen.dart';
import '../screens/product_list_screen.dart';
import '../screens/staff_list_screen.dart';
import '../screens/login_screen.dart';
import '../screens/pos_screen.dart';
import '../screens/sales_history_screen.dart';
import '../widgets/main_scaffold.dart';
import '../providers/auth_provider.dart';

import 'package:flutter/widgets.dart';
import '../screens/license_screen.dart';
import '../providers/license_provider.dart';

GoRouter createRouter(AuthProvider authProvider, LicenseProvider licenseProvider) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: Listenable.merge([authProvider, licenseProvider]),
    redirect: (context, state) {
      // 1. Check Licensing First
      if (licenseProvider.isLoading) return null;
      
      final isLicensed = licenseProvider.isLicenseValid;
      final atLicenseScreen = state.matchedLocation == '/license';
      
      if (!isLicensed) {
        return atLicenseScreen ? null : '/license';
      }
      
      if (atLicenseScreen && isLicensed) {
        return '/';
      }

      // 2. Check Authentication
      final loggedIn = authProvider.isAuthenticated;
      final loggingIn = state.matchedLocation == '/login';

      if (!loggedIn) return loggingIn ? null : '/login';
      if (loggingIn) return '/';

      // 3. RBAC Check for Staff Management
      if (state.matchedLocation == '/staff') {
        final isAdmin = authProvider.currentUser?.role == 'Admin';
        if (!isAdmin) return '/';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/license', builder: (context, state) => const LicenseScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) => MainScaffold(child: child),
        routes: [
          GoRoute(path: '/', builder: (context, state) => const DashboardScreen()),
          GoRoute(path: '/categories', builder: (context, state) => const CategoryListScreen()),
          GoRoute(path: '/products', builder: (context, state) => const ProductListScreen()),
          GoRoute(path: '/staff', builder: (context, state) => const StaffListScreen()),
          GoRoute(path: '/pos', builder: (context, state) => const POSScreen()),
          GoRoute(path: '/history', builder: (context, state) => const SalesHistoryScreen()),
        ],
      ),
    ],
  );
}
