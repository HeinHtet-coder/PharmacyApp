import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/product_provider.dart';
import '../providers/category_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/app_localizations.dart';
import '../models/category.dart';
import '../models/product.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  String? _selectedCategoryId;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final categories = context.watch<CategoryProvider>().categories;
    final productProvider = context.watch<ProductProvider>();
    final authProvider = context.watch<AuthProvider>();
    final localeProvider = context.watch<LocaleProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final isMobile = MediaQuery.of(context).size.width <= 900;

    var products = _selectedCategoryId == null
        ? productProvider.products
        : productProvider.getProductsByCategory(_selectedCategoryId!);

    if (_searchQuery.isNotEmpty) {
      products = products.where((p) => p.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.translate('products')),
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
      body: Column(
        children: [
          // Search + filter bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: l10n.translate('search_products'),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(icon: const Icon(Icons.clear), onPressed: () { setState(() { _searchController.clear(); _searchQuery = ''; }); })
                          : null,
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                ),
                if (categories.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        value: _selectedCategoryId,
                        hint: Text(l10n.translate('all')),
                        items: [
                          DropdownMenuItem<String?>(value: null, child: Text(l10n.translate('all'))),
                          ...categories.map((c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.name))),
                        ],
                        onChanged: (val) => setState(() => _selectedCategoryId = val),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Product grid/list
          Expanded(
            child: products.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inventory_2_outlined, size: 80, color: colorScheme.outlineVariant),
                        const SizedBox(height: 16),
                        Text(l10n.translate('no_products_found'), style: Theme.of(context).textTheme.titleMedium?.copyWith(color: colorScheme.outline)),
                      ],
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth > 500;
                      if (isWide) {
                        return GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: (constraints.maxWidth / 240).floor().clamp(2, 4),
                            childAspectRatio: 0.8,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: products.length,
                          itemBuilder: (context, index) => _ProductGridCard(
                            product: products[index],
                            categories: categories,
                            provider: productProvider,
                            allCategories: categories,
                          ),
                        );
                      } else {
                        return ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: products.length,
                          itemBuilder: (context, index) => _ProductListCard(
                            product: products[index],
                            categories: categories,
                            provider: productProvider,
                            allCategories: categories,
                          ),
                        );
                      }
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: authProvider.currentUser?.role == 'Cashier' 
        ? null 
        : FloatingActionButton.extended(
            onPressed: () {
              if (categories.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.translate('no_categories_found')), behavior: SnackBarBehavior.floating));
                return;
              }
              _showProductDialog(context, categories);
            },
            icon: const Icon(Icons.add),
            label: Text(l10n.translate('add_product')),
          ),
    );
  }

  void _showProductDialog(BuildContext context, List<Category> categories, {Product? product}) {
    final l10n = AppLocalizations.of(context)!;
    final authProvider = context.read<AuthProvider>();
    final isAdmin = authProvider.isAdmin;
    
    final nameController = TextEditingController(text: product?.name ?? '');
    final priceController = TextEditingController(text: product?.price.toString() ?? '');
    final stockController = TextEditingController(text: product?.stockQuantity.toString() ?? '');
    final descController = TextEditingController(text: product?.description ?? '');
    final barcodeController = TextEditingController(text: product?.barcode ?? '');
    final costPriceController = TextEditingController(text: product?.costPrice?.toString() ?? '');
    String selectedCatId = product?.categoryId ?? categories.first.id;
    String? capturedImagePath = product?.imagePath;
    final isEditing = product != null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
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
                    decoration: BoxDecoration(color: Theme.of(ctx).colorScheme.tertiaryContainer, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.inventory_2_rounded),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isEditing ? l10n.translate('edit_product') : l10n.translate('new_product'),
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ]),
                const SizedBox(height: 24),
                
                // Image Picker
                Center(
                  child: InkWell(
                    onTap: () async {
                      final picker = ImagePicker();
                      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
                      if (image != null) {
                        setDialogState(() {
                          capturedImagePath = image.path;
                        });
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                        image: capturedImagePath != null
                            ? DecorationImage(
                                image: FileImage(File(capturedImagePath!)),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: capturedImagePath == null
                          ? const Icon(Icons.add_a_photo_outlined, size: 40)
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                
                DropdownButtonFormField<String>(
                  initialValue: selectedCatId,
                  decoration: InputDecoration(labelText: l10n.translate('category'), prefixIcon: const Icon(Icons.category_outlined)),
                  items: categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                  onChanged: (val) { if (val != null) setDialogState(() => selectedCatId = val); },
                ),
                const SizedBox(height: 16),
                TextField(controller: nameController, decoration: InputDecoration(labelText: l10n.translate('product_name'), prefixIcon: const Icon(Icons.medication_outlined)), autofocus: true),
                const SizedBox(height: 16),
                TextField(
                  controller: descController,
                  decoration: InputDecoration(labelText: l10n.translate('description'), prefixIcon: const Icon(Icons.notes_outlined)),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: barcodeController,
                  decoration: const InputDecoration(labelText: 'Barcode (Optional)', prefixIcon: Icon(Icons.qr_code_scanner)),
                ),
                const SizedBox(height: 16),
                
                // Price, Cost & Stock row (with Wrap for responsiveness)
                Wrap(
                  spacing: 12,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: 160,
                      child: TextField(
                        controller: priceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: l10n.translate('price'), prefixIcon: const Icon(Icons.attach_money)),
                      ),
                    ),
                    if (isAdmin)
                      SizedBox(
                        width: 160,
                        child: TextField(
                          controller: costPriceController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Buying Price (Cost)', prefixIcon: Icon(Icons.price_change_outlined)),
                        ),
                      ),
                    SizedBox(
                      width: 160,
                      child: TextField(
                        controller: stockController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: l10n.translate('stock'), prefixIcon: const Icon(Icons.numbers)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.translate('cancel'))),
            FilledButton.icon(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                final price = double.tryParse(priceController.text) ?? 0.0;
                final stock = int.tryParse(stockController.text) ?? 0;
                final desc = descController.text.trim();
                final barcode = barcodeController.text.trim();
                
                // Only use controller value if Admin, otherwise preserve existing if editing
                final costPrice = isAdmin 
                    ? double.tryParse(costPriceController.text) 
                    : (isEditing ? product.costPrice : null);
                    
                final provider = ctx.read<ProductProvider>();
                if (isEditing) {
                  provider.updateProduct(product.id, selectedCatId, name, price, stock, imagePath: capturedImagePath, description: desc, barcode: barcode.isEmpty ? null : barcode, costPrice: costPrice);
                } else {
                  provider.addProduct(selectedCatId, name, price, stock, imagePath: capturedImagePath, description: desc, barcode: barcode.isEmpty ? null : barcode, costPrice: costPrice);
                }
                Navigator.pop(ctx);
              },
              icon: const Icon(Icons.check, size: 18),
              label: Text(l10n.translate('save')),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, AuthProvider authProvider, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.translate('logout')),
        content: const Text('Are you sure you want to logout?'),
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

  void _showProductDetail(BuildContext context, Product product, List<Category> categories) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final catName = categories.where((c) => c.id == product.categoryId).firstOrNull?.name ?? '—';
    final isLowStock = product.stockQuantity < 10;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        contentPadding: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Image Header
              Stack(
                children: [
                  Container(
                    height: 200,
                    width: double.infinity,
                    color: colorScheme.surfaceContainerHighest,
                    child: product.imagePath != null
                        ? Image.file(File(product.imagePath!), fit: BoxFit.cover)
                        : Icon(Icons.medication_outlined, size: 64, color: colorScheme.outlineVariant),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: IconButton.filledTonal(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ],
              ),
              
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(8)),
                          child: Text(catName, style: TextStyle(color: colorScheme.onSecondaryContainer, fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                        const Spacer(),
                        if (isLowStock)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: colorScheme.errorContainer, borderRadius: BorderRadius.circular(8)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.warning_amber_rounded, size: 14, color: colorScheme.error),
                                const SizedBox(width: 4),
                                Text(l10n.translate('stock'), style: TextStyle(color: colorScheme.error, fontWeight: FontWeight.bold, fontSize: 12)),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(product.name, style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('\$${product.price.toStringAsFixed(2)}', style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 24)),
                    const SizedBox(height: 16),
                    
                    // Stock Info
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        children: [
                          Icon(Icons.inventory_2_outlined, color: colorScheme.outline, size: 20),
                          const SizedBox(width: 8),
                          Text('${l10n.translate('stock')}: ', style: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.w500)),
                          Text(product.stockQuantity.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    
                    if (product.description != null && product.description!.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text(l10n.translate('description'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 8),
                      Text(
                        product.description!,
                        style: TextStyle(color: colorScheme.onSurfaceVariant, height: 1.5),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.translate('close')),
          ),
        ],
      ),
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  final Product product;
  final List<Category> categories;
  final ProductProvider provider;
  final List<Category> allCategories;

  const _ProductGridCard({required this.product, required this.categories, required this.provider, required this.allCategories});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final catName = categories.where((c) => c.id == product.categoryId).firstOrNull?.name ?? '—';
    final isLowStock = product.stockQuantity < 10;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.findAncestorStateOfType<_ProductListScreenState>()?._showProductDetail(context, product, allCategories),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image or Placeholder
            Expanded(
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    color: colorScheme.surfaceContainerHighest,
                    child: product.imagePath != null
                        ? Image.file(File(product.imagePath!), fit: BoxFit.cover)
                        : Icon(Icons.medication_outlined, size: 48, color: colorScheme.outlineVariant),
                  ),
                  if (context.read<AuthProvider>().currentUser?.role != 'Cashier')
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: colorScheme.surface.withValues(alpha: 0.8), shape: BoxShape.circle),
                          child: InkWell(onTap: () => _edit(context), child: Icon(Icons.edit_outlined, size: 16, color: colorScheme.primary)),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: colorScheme.surface.withValues(alpha: 0.8), shape: BoxShape.circle),
                          child: InkWell(onTap: () => provider.deleteProduct(product.id), child: Icon(Icons.delete_outline, size: 16, color: colorScheme.error)),
                        ),
                      ]),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(6)),
                    child: Text(catName, style: TextStyle(fontSize: 10, color: colorScheme.onSecondaryContainer, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 6),
                  Text(product.name, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Flexible(
                        child: Text('\$${product.price.toStringAsFixed(2)}', style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 14), overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isLowStock ? colorScheme.errorContainer : colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('${product.stockQuantity} ${AppLocalizations.of(context)!.translate('stock')}', style: TextStyle(fontSize: 10, color: isLowStock ? colorScheme.onErrorContainer : colorScheme.onPrimaryContainer, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _edit(BuildContext context) {
    // Re-use logic from ProductListScreen
    context.findAncestorStateOfType<_ProductListScreenState>()?._showProductDialog(context, allCategories, product: product);
  }
}

class _ProductListCard extends StatelessWidget {
  final Product product;
  final List<Category> categories;
  final ProductProvider provider;
  final List<Category> allCategories;

  const _ProductListCard({required this.product, required this.categories, required this.provider, required this.allCategories});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final catName = categories.where((c) => c.id == product.categoryId).firstOrNull?.name ?? '—';
    final isLowStock = product.stockQuantity < 10;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.findAncestorStateOfType<_ProductListScreenState>()?._showProductDetail(context, product, allCategories),
          child: Padding(
            padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 56, height: 56,
                  color: colorScheme.surfaceContainerHighest,
                  child: product.imagePath != null
                      ? Image.file(File(product.imagePath!), fit: BoxFit.cover)
                      : Icon(Icons.medication_outlined, size: 28, color: colorScheme.outlineVariant),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(product.name, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                Row(children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(6)), 
                      child: Text(catName, style: TextStyle(fontSize: 10, color: colorScheme.onSecondaryContainer, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: isLowStock ? colorScheme.errorContainer : colorScheme.primaryContainer, borderRadius: BorderRadius.circular(6)), 
                      child: Text('${product.stockQuantity} ${AppLocalizations.of(context)!.translate('stock')}', style: TextStyle(fontSize: 10, color: isLowStock ? colorScheme.onErrorContainer : colorScheme.onPrimaryContainer, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ]),
              ])),
              Text('\$${product.price.toStringAsFixed(2)}', style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 15)),
              if (context.read<AuthProvider>().currentUser?.role != 'Cashier')
                IconButton(icon: Icon(Icons.more_vert, color: colorScheme.outline), onPressed: () => _showActions(context)),
            ],
          ),
        ),
      ),
    ),
  );
}

  void _showActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 16),
          Text(product.name, style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ListTile(leading: const Icon(Icons.edit_outlined), title: Text(AppLocalizations.of(ctx)!.translate('edit_product')), onTap: () {
            Navigator.pop(ctx);
            context.findAncestorStateOfType<_ProductListScreenState>()?._showProductDialog(context, allCategories, product: product);
          }),
          ListTile(leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error), title: Text(AppLocalizations.of(ctx)!.translate('delete'), style: TextStyle(color: Theme.of(ctx).colorScheme.error)), onTap: () { provider.deleteProduct(product.id); Navigator.pop(ctx); }),
        ]),
      ),
    );
  }
}
