import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/app_localizations.dart';

class MainScaffold extends StatelessWidget {
  final Widget child;

  const MainScaffold({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final authProvider = context.watch<AuthProvider>();
    final currentUser = authProvider.currentUser;
    final localeProvider = context.watch<LocaleProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final l10n = AppLocalizations.of(context)!;

    final isAdmin = currentUser?.role == 'Admin';

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 600) {
          return _buildDesktopLayout(context, location, currentUser, authProvider, localeProvider, themeProvider, l10n, child, isAdmin);
        } else {
          return _buildMobileLayout(context, location, currentUser, authProvider, localeProvider, themeProvider, l10n, child, isAdmin);
        }
      },
    );
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    String location,
    dynamic currentUser,
    AuthProvider authProvider,
    LocaleProvider localeProvider,
    ThemeProvider themeProvider,
    AppLocalizations l10n,
    Widget child,
    bool isAdmin,
  ) {
    final destinations = _getDestinations(l10n, isAdmin);
    final currentIndex = _calculateSelectedIndex(location, isAdmin);
    final isShort = MediaQuery.of(context).size.height < 600;

    return Scaffold(
      body: Row(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: NavigationRail(
                      selectedIndex: currentIndex,
                      onDestinationSelected: (int index) => _onItemTapped(index, context, isAdmin),
                      labelType: isShort ? NavigationRailLabelType.none : NavigationRailLabelType.selected,
                      extended: false,
                      leading: Column(
                        children: [
                          const SizedBox(height: 8),
                          CircleAvatar(
                            radius: isShort ? 16 : 22,
                            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                            child: Text(
                              currentUser?.name.substring(0, 1).toUpperCase() ?? '?',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onPrimaryContainer,
                                fontSize: isShort ? 12 : 16,
                              ),
                            ),
                          ),
                          if (!isShort && currentUser != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: SizedBox(
                                width: 60,
                                child: Text(
                                  currentUser.name,
                                  style: Theme.of(context).textTheme.labelSmall,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                      trailing: (Platform.isAndroid || Platform.isIOS) ? null : Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  onPressed: localeProvider.toggleLocale,
                                  icon: const Icon(Icons.language, size: 20),
                                  tooltip: l10n.translate('language'),
                                  constraints: isShort ? const BoxConstraints(minWidth: 40, minHeight: 40) : null,
                                ),
                                IconButton(
                                  onPressed: themeProvider.toggleTheme,
                                  icon: Icon(themeProvider.isDarkMode ? Icons.light_mode : Icons.dark_mode, size: 20),
                                  tooltip: l10n.translate('theme'),
                                  constraints: isShort ? const BoxConstraints(minWidth: 40, minHeight: 40) : null,
                                ),
                                IconButton(
                                  onPressed: () => _confirmLogout(context, authProvider, l10n),
                                  icon: const Icon(Icons.logout, size: 20),
                                  tooltip: l10n.translate('logout'),
                                  constraints: isShort ? const BoxConstraints(minWidth: 40, minHeight: 40) : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      destinations: destinations.map((d) => NavigationRailDestination(
                        icon: d.icon,
                        selectedIcon: d.selectedIcon,
                        label: Text(d.label),
                      )).toList(),
                    ),
                  ),
                ),
              );
            },
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(
    BuildContext context,
    String location,
    dynamic currentUser,
    AuthProvider authProvider,
    LocaleProvider localeProvider,
    ThemeProvider themeProvider,
    AppLocalizations l10n,
    Widget child,
    bool isAdmin,
  ) {
    final destinations = _getDestinations(l10n, isAdmin);
    final currentIndex = _calculateSelectedIndex(location, isAdmin);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (int index) => _onItemTapped(index, context, isAdmin),
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        destinations: destinations.map((d) => NavigationDestination(
          icon: d.icon,
          selectedIcon: d.selectedIcon,
          label: d.label,
        )).toList(),
      ),
    );
  }

  List<_Destination> _getDestinations(AppLocalizations l10n, bool isAdmin) {
    final items = [
      _Destination(
        icon: const Icon(Icons.dashboard_outlined),
        selectedIcon: const Icon(Icons.dashboard),
        label: l10n.translate('dashboard'),
        path: '/',
      ),
      _Destination(
        icon: const Icon(Icons.point_of_sale_outlined),
        selectedIcon: const Icon(Icons.point_of_sale),
        label: l10n.translate('pos'),
        path: '/pos',
      ),
      _Destination(
        icon: const Icon(Icons.category_outlined),
        selectedIcon: const Icon(Icons.category),
        label: l10n.translate('categories'),
        path: '/categories',
      ),
      _Destination(
        icon: const Icon(Icons.inventory_2_outlined),
        selectedIcon: const Icon(Icons.inventory),
        label: l10n.translate('products'),
        path: '/products',
      ),
      _Destination(
        icon: const Icon(Icons.history_outlined),
        selectedIcon: const Icon(Icons.history),
        label: l10n.translate('sales_history'),
        path: '/history',
      ),
    ];

    if (isAdmin) {
      items.add(_Destination(
        icon: const Icon(Icons.people_outlined),
        selectedIcon: const Icon(Icons.people),
        label: l10n.translate('staff'),
        path: '/staff',
      ));
    }
    return items;
  }

  int _calculateSelectedIndex(String location, bool isAdmin) {
    // We only need paths for index calculation, labels are secondary here
    final destinations = _getDestinations(AppLocalizations(const Locale('en')), isAdmin);
    for (int i = 0; i < destinations.length; i++) {
      if (location == destinations[i].path || (destinations[i].path != '/' && location.startsWith(destinations[i].path))) {
        return i;
      }
    }
    return 0;
  }

  void _onItemTapped(int index, BuildContext context, bool isAdmin) {
    final destinations = _getDestinations(AppLocalizations.of(context)!, isAdmin);
    if (index >= 0 && index < destinations.length) {
      context.go(destinations[index].path);
    }
  }

  void _confirmLogout(BuildContext context, AuthProvider authProvider, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.translate('logout')),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              authProvider.logout();
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: Text(l10n.translate('logout')),
          ),
        ],
      ),
    );
  }
}

class _Destination {
  final Widget icon;
  final Widget selectedIcon;
  final String label;
  final String path;

  _Destination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.path,
  });
}
