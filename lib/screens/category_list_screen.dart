import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/category_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/product_provider.dart';
import '../models/category.dart';
import '../utils/app_localizations.dart';

class CategoryListScreen extends StatelessWidget {
  const CategoryListScreen({super.key});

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
        title: Text(l10n.translate('categories')),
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
      body: Consumer<CategoryProvider>(
        builder: (context, provider, child) {
          final categories = provider.categories;

          if (categories.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.category_outlined, size: 80, color: colorScheme.outlineVariant),
                  const SizedBox(height: 16),
                  Text(l10n.translate('no_categories_found'), style: Theme.of(context).textTheme.titleMedium?.copyWith(color: colorScheme.outline)),
                  const SizedBox(height: 4),
                  Text(l10n.translate('tap_to_create_category'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.outlineVariant)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              return _CategoryCard(category: categories[index], provider: provider);
            },
          );
        },
      ),
      floatingActionButton: authProvider.currentUser?.role == 'Cashier' 
        ? null 
        : FloatingActionButton.extended(
            onPressed: () => _showCategoryDialog(context),
            icon: const Icon(Icons.add),
            label: Text(l10n.translate('add_category')),
          ),
    );
  }

  void _showCategoryDialog(BuildContext context, {Category? category}) {
    final l10n = AppLocalizations.of(context)!;
    final nameController = TextEditingController(text: category?.name ?? '');
    final descController = TextEditingController(text: category?.description ?? '');
    final isEditing = category != null;

    showDialog(
      context: context,
      builder: (context) => _StyledDialog(
        title: isEditing ? l10n.translate('edit_category') : l10n.translate('new_category'),
        icon: Icons.category_rounded,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: l10n.translate('category_name'), prefixIcon: const Icon(Icons.label_outline)),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: InputDecoration(labelText: l10n.translate('description'), prefixIcon: const Icon(Icons.notes_outlined)),
              maxLines: 2,
            ),
          ],
        ),
        onSave: () {
          if (nameController.text.trim().isEmpty) return;
          final provider = context.read<CategoryProvider>();
          if (isEditing) {
            provider.updateCategory(category.id, nameController.text.trim(), descController.text.trim());
          } else {
            provider.addCategory(nameController.text.trim(), descController.text.trim());
          }
          Navigator.pop(context);
        },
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
}

class _CategoryCard extends StatelessWidget {
  final Category category;
  final CategoryProvider provider;

  const _CategoryCard({required this.category, required this.provider});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final colors = [
      colorScheme.primaryContainer,
      colorScheme.tertiaryContainer,
      colorScheme.secondaryContainer,
    ];
    final onColors = [
      colorScheme.onPrimaryContainer,
      colorScheme.onTertiaryContainer,
      colorScheme.onSecondaryContainer,
    ];
    final idx = category.name.codeUnitAt(0) % 3;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onLongPress: () {},
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: colors[idx],
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      category.name.substring(0, 1).toUpperCase(),
                      style: TextStyle(
                        color: onColors[idx],
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(category.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      if (category.description.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          category.description,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.outline),
                        ),
                      ],
                    ],
                  ),
                ),
                if (context.read<AuthProvider>().currentUser?.role != 'Cashier') ...[
                  IconButton(
                    icon: Icon(Icons.edit_outlined, color: colorScheme.primary),
                    onPressed: () => _showEditDialog(context),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: colorScheme.error),
                    onPressed: () => _confirmDelete(context),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final nameController = TextEditingController(text: category.name);
    final descController = TextEditingController(text: category.description);

    showDialog(
      context: context,
      builder: (ctx) => _StyledDialog(
        title: l10n.translate('edit_category'),
        icon: Icons.category_rounded,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: InputDecoration(labelText: l10n.translate('category_name'), prefixIcon: const Icon(Icons.label_outline)), autofocus: true),
            const SizedBox(height: 16),
            TextField(controller: descController, decoration: InputDecoration(labelText: l10n.translate('description'), prefixIcon: const Icon(Icons.notes_outlined)), maxLines: 2),
          ],
        ),
        onSave: () {
          if (nameController.text.trim().isEmpty) return;
          provider.updateCategory(category.id, nameController.text.trim(), descController.text.trim());
          Navigator.pop(ctx);
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final productProvider = context.read<ProductProvider>();
    final hasProducts = productProvider.products.any((p) => p.categoryId == category.id);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.translate('delete')),
        content: hasProducts 
            ? Text(l10n.translate('category_has_products'))
            : Text(l10n.translate('delete_confirmation').replaceFirst('{name}', category.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.translate('cancel'))),
          if (!hasProducts)
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
              onPressed: () { provider.deleteCategory(category.id); Navigator.pop(ctx); },
              child: Text(l10n.translate('delete')),
            ),
        ],
      ),
    );
  }
}

/// A reusable styled dialog with a header and consistent padding.
class _StyledDialog extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget content;
  final VoidCallback onSave;

  const _StyledDialog({required this.title, required this.icon, required this.content, required this.onSave});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AlertDialog(
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: colorScheme.primaryContainer, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: colorScheme.onPrimaryContainer),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
      ]),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: content,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(AppLocalizations.of(context)!.translate('cancel'))),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: onSave, 
          icon: const Icon(Icons.check, size: 18), 
          label: Text(AppLocalizations.of(context)!.translate('save')),
        ),
      ],
    );
  }
}
