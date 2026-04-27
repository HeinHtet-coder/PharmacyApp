import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/staff_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/theme_provider.dart';
import '../models/staff.dart';
import '../utils/app_localizations.dart';

class StaffListScreen extends StatelessWidget {
  const StaffListScreen({super.key});

  static const _roles = ['Admin', 'Pharmacist', 'Cashier'];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final authProvider = context.watch<AuthProvider>();
    final localeProvider = context.watch<LocaleProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final isMobile = MediaQuery.of(context).size.width <= 900;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.translate('staff_and_roles')),
        backgroundColor: colorScheme.surface,
        actions: [
          if (isMobile) ...[
            IconButton(
              onPressed: localeProvider.toggleLocale,
              icon: const Icon(Icons.language),
            ),
            IconButton(
              onPressed: themeProvider.toggleTheme,
              icon: Icon(themeProvider.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            ),
            IconButton(
              onPressed: () => _confirmLogout(context, authProvider, l10n),
              icon: const Icon(Icons.logout),
            ),
          ],
        ],
      ),
      body: Consumer<StaffProvider>(
        builder: (context, provider, _) {
          final staffList = provider.staff;

          if (staffList.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.people_outlined, size: 80, color: colorScheme.outlineVariant),
                  const SizedBox(height: 16),
                  Text(l10n.translate('no_staff_yet'), style: Theme.of(context).textTheme.titleMedium?.copyWith(color: colorScheme.outline)),
                  const SizedBox(height: 4),
                  Text(l10n.translate('tap_to_add_staff'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.outlineVariant)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: staffList.length,
            itemBuilder: (context, index) {
              return _StaffCard(staff: staffList[index], provider: provider);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showStaffDialog(context),
        icon: const Icon(Icons.person_add_rounded),
        label: Text(l10n.translate('add_staff')),
      ),
    );
  }

  void _confirmLogout(BuildContext context, AuthProvider authProvider, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.translate('logout')),
        content: Text(l10n.translate('logout_confirmation')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.translate('cancel'))),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              authProvider.logout();
            },
            child: Text(l10n.translate('logout')),
          ),
        ],
      ),
    );
  }

  void _showStaffDialog(BuildContext context, {Staff? staff}) {
    final l10n = AppLocalizations.of(context)!;
    final nameController = TextEditingController(text: staff?.name ?? '');
    final pinController = TextEditingController(text: staff?.pin ?? '');
    String selectedRole = staff?.role ?? 'Cashier';
    final isEditing = staff != null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          scrollable: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getRoleColor(selectedRole).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.person_rounded, color: _getRoleColor(selectedRole)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isEditing ? l10n.translate('edit_staff') : l10n.translate('new_staff_member'),
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                ]),
                const SizedBox(height: 24),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(labelText: l10n.translate('full_name'), prefixIcon: const Icon(Icons.person_outline)),
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: InputDecoration(labelText: l10n.translate('role'), prefixIcon: const Icon(Icons.badge_outlined)),
                  items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(l10n.translate(r.toLowerCase())))).toList(),
                  onChanged: (val) { if (val != null) setS(() => selectedRole = val); },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: pinController,
                  decoration: InputDecoration(
                    labelText: l10n.translate('login_pin'),
                    prefixIcon: const Icon(Icons.lock_outline),
                    hintText: '••••',
                    counterText: '',
                  ),
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  obscureText: true,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.translate('cancel'))),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () {
                final name = nameController.text.trim();
                final pin = pinController.text.trim();
                if (name.isEmpty || pin.length != 4) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(l10n.translate('fields_required')), behavior: SnackBarBehavior.floating));
                  return;
                }
                final provider = ctx.read<StaffProvider>();
                if (isEditing) {
                  try {
                    provider.updateStaff(staff.id, name, selectedRole, pin);
                    Navigator.pop(ctx);
                  } catch (e) {
                    Navigator.pop(ctx);
                    if (e.toString().contains('error_last_admin')) {
                      _showErrorDialog(context, l10n.translate('error'), l10n.translate('error_last_admin'));
                    }
                  }
                } else {
                  provider.addStaff(name, selectedRole, pin);
                  Navigator.pop(ctx);
                }
              },
              icon: const Icon(Icons.check, size: 18),
              label: Text(l10n.translate('save')),
            ),
          ],
        ),
      ),
    );
  }

  static Color _getRoleColor(String role) {
    switch (role) {
      case 'Admin': return Colors.redAccent;
      case 'Pharmacist': return Colors.teal;
      case 'Cashier': return Colors.blueAccent;
      default: return Colors.grey;
    }
  }

  static void _showErrorDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }
}


class _StaffCard extends StatelessWidget {
  final Staff staff;
  final StaffProvider provider;

  const _StaffCard({required this.staff, required this.provider});

  Color get _roleColor {
    switch (staff.role) {
      case 'Admin': return Colors.redAccent;
      case 'Pharmacist': return Colors.teal;
      case 'Cashier': return Colors.blueAccent;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Avatar with role color
                CircleAvatar(
                  radius: 26,
                  backgroundColor: _roleColor.withValues(alpha: 0.15),
                  child: Text(
                    staff.name.substring(0, 1).toUpperCase(),
                    style: TextStyle(color: _roleColor, fontWeight: FontWeight.bold, fontSize: 20),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(staff.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, letterSpacing: 0.2)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _roleColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: _roleColor.withValues(alpha: 0.2)),
                            ),
                            child: Text(
                              l10n.translate(staff.role.toLowerCase()),
                              style: TextStyle(color: _roleColor, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (staff.id == context.read<AuthProvider>().currentUser?.id)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
                              ),
                              child: Text(
                                l10n.translate('currently_used_you'),
                                style: const TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.edit_outlined, color: colorScheme.primary),
                  onPressed: () => context.findAncestorWidgetOfExactType<StaffListScreen>() != null
                      ? _edit(context)
                      : _edit(context),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline, color: colorScheme.error),
                  onPressed: () => _confirmDelete(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _edit(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final nameController = TextEditingController(text: staff.name);
    final pinController = TextEditingController(text: staff.pin);
    String selectedRole = staff.role;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l10n.translate('edit_staff'), style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  TextField(controller: nameController, decoration: InputDecoration(labelText: l10n.translate('full_name'), prefixIcon: const Icon(Icons.person_outline)), autofocus: true),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    decoration: InputDecoration(labelText: l10n.translate('role'), prefixIcon: const Icon(Icons.badge_outlined)),
                    items: StaffListScreen._roles.map((r) => DropdownMenuItem(value: r, child: Text(l10n.translate(r.toLowerCase())))).toList(),
                    onChanged: (val) { if (val != null) setS(() => selectedRole = val); },
                  ),
                  const SizedBox(height: 16),
                  TextField(controller: pinController, decoration: InputDecoration(labelText: l10n.translate('login_pin'), prefixIcon: const Icon(Icons.lock_outline)), keyboardType: TextInputType.number, maxLength: 4, obscureText: true),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.translate('cancel'))),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () {
                        final name = nameController.text.trim();
                        final pin = pinController.text.trim();
                        if (name.isEmpty || pin.length != 4) return;
                        final provider = context.read<StaffProvider>();

                        try {
                          provider.updateStaff(staff.id, name, selectedRole, pin);
                          Navigator.pop(ctx);
                        } catch (e) {
                          Navigator.pop(ctx);
                          if (e.toString().contains('error_last_admin')) {
                             StaffListScreen._showErrorDialog(context, l10n.translate('error'), l10n.translate('error_last_admin'));
                          }
                        }
                      },
                      icon: const Icon(Icons.check, size: 18),
                      label: Text(l10n.translate('save')),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    final authProvider = context.read<AuthProvider>();
    final isSelf = staff.id == authProvider.currentUser?.id;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Staff'),
        content: Text(isSelf 
          ? 'Are you sure you want to remove YOUR account? You will be logged out automatically.' 
          : 'Remove "${staff.name}" from the system?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () async { 
              final l10n = AppLocalizations.of(context)!;
              final navigator = Navigator.of(ctx);
              navigator.pop(); // close confirm dialog
              try {
                await provider.deleteStaff(staff.id); 
                if (isSelf) {
                  authProvider.logout();
                }
              } catch (e) {
                if (e.toString().contains('error_last_admin')) {
                  if (!context.mounted) return;
                  StaffListScreen._showErrorDialog(context, l10n.translate('error'), l10n.translate('error_last_admin'));
                }
              }
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}
