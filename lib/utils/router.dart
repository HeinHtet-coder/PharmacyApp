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

GoRouter createRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: authProvider,
    redirect: (context, state) {
      final loggedIn = authProvider.isAuthenticated;
      final loggingIn = state.matchedLocation == '/login';

      if (!loggedIn) return loggingIn ? null : '/login';
      if (loggingIn) return '/';

      // RBAC Check for Staff Management
      if (state.matchedLocation == '/staff') {
        final isAdmin = authProvider.currentUser?.role == 'Admin';
        if (!isAdmin) return '/';
      }

      return null;
    },
    routes: [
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
