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

enum StockFilter { all, inStock, outOfStock }
enum SortMode { none, priceLowToHigh, priceHighToLow }

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  String? _selectedCategoryId;
  String _searchQuery = '';
  final _searchController = TextEditingController();
  StockFilter _stockFilter = StockFilter.all;
  SortMode _sortMode = SortMode.none;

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
      final query = _searchQuery.toLowerCase();
      products = products.where((p) {
        final matchesName = p.name.toLowerCase().contains(query);
        final matchesDescription = p.description?.toLowerCase().contains(query) ?? false;
        return matchesName || matchesDescription;
      }).toList();
    }

    // Apply Stock Filter
    if (_stockFilter == StockFilter.inStock) {
      products = products.where((p) => p.stockQuantity > 0).toList();
    } else if (_stockFilter == StockFilter.outOfStock) {
      products = products.where((p) => p.stockQuantity == 0).toList();
    }

    // Apply Sorting
    if (_sortMode == SortMode.priceLowToHigh) {
      products.sort((a, b) => a.price.compareTo(b.price));
    } else if (_sortMode == SortMode.priceHighToLow) {
      products.sort((a, b) => b.price.compareTo(a.price));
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
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: () => _showFilterSheet(context),
                  icon: Badge(
                    label: _getActiveFilterCount() > 0 ? Text(_getActiveFilterCount().toString()) : null,
                    isLabelVisible: _getActiveFilterCount() > 0,
                    child: const Icon(Icons.filter_list_rounded),
                  ),
                  tooltip: l10n.translate('filter'),
                ),
              ],
            ),
          ),

          // Horizontal Category Chips
          if (categories.isNotEmpty)
            Container(
              height: 50,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: categories.length + 1,
                itemBuilder: (context, index) {
                  final isAll = index == 0;
                  final category = isAll ? null : categories[index - 1];
                  final isSelected = _selectedCategoryId == category?.id;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(isAll ? l10n.translate('all') : category!.name),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedCategoryId = isAll ? null : (selected ? category!.id : null);
                        });
                      },
                      showCheckmark: false,
                      selectedColor: colorScheme.primaryContainer,
                      labelStyle: TextStyle(
                        color: isSelected ? colorScheme.onPrimaryContainer : colorScheme.onSurface,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  );
                },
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

  int _getActiveFilterCount() {
    int count = 0;
    if (_selectedCategoryId != null) count++;
    if (_stockFilter != StockFilter.all) count++;
    if (_sortMode != SortMode.none) count++;
    return count;
  }

  void _showFilterSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isMobile = MediaQuery.of(context).size.width <= 900;

    if (isMobile) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => DraggableScrollableSheet(
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          minChildSize: 0.5,
          expand: false,
          builder: (context, scrollController) => _FilterContent(
            scrollController: scrollController,
            initialCategoryId: _selectedCategoryId,
            initialStockFilter: _stockFilter,
            initialSortMode: _sortMode,
            onApply: (cat, stock, sort) {
              setState(() {
                _selectedCategoryId = cat;
                _stockFilter = stock;
                _sortMode = sort;
              });
              Navigator.pop(ctx);
            },
          ),
        ),
      );
    } else {
      // Desktop Side Panel (Right)
      showGeneralDialog(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Filter',
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (ctx, anim1, anim2) {
          return Align(
            alignment: Alignment.centerRight,
            child: Material(
              elevation: 16,
              child: Container(
                width: 380,
                height: double.infinity,
                padding: EdgeInsets.zero,
                child: _FilterContent(
                  initialCategoryId: _selectedCategoryId,
                  initialStockFilter: _stockFilter,
                  initialSortMode: _sortMode,
                  onApply: (cat, stock, sort) {
                    setState(() {
                      _selectedCategoryId = cat;
                      _stockFilter = stock;
                      _sortMode = sort;
                    });
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ),
          );
        },
        transitionBuilder: (ctx, anim1, anim2, child) {
          return SlideTransition(
            position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero).animate(anim1),
            child: child,
          );
        },
      );
    }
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
                  value: selectedCatId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.translate('category'), 
                    prefixIcon: const Icon(Icons.category_outlined),
                  ),
                  items: categories.map((c) => DropdownMenuItem(
                    value: c.id, 
                    child: Text(c.name, softWrap: true),
                  )).toList(),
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
                  decoration: InputDecoration(labelText: l10n.translate('barcode_optional'), prefixIcon: const Icon(Icons.qr_code_scanner)),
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
                          decoration: InputDecoration(labelText: l10n.translate('buying_price'), prefixIcon: const Icon(Icons.price_change_outlined)),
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

class _FilterContent extends StatefulWidget {
  final ScrollController? scrollController;
  final String? initialCategoryId;
  final StockFilter initialStockFilter;
  final SortMode initialSortMode;
  final Function(String?, StockFilter, SortMode) onApply;

  const _FilterContent({
    this.scrollController,
    required this.initialCategoryId,
    required this.initialStockFilter,
    required this.initialSortMode,
    required this.onApply,
  });

  @override
  State<_FilterContent> createState() => _FilterContentState();
}

class _FilterContentState extends State<_FilterContent> {
  String? _tempCategoryId;
  late StockFilter _tempStockFilter;
  late SortMode _tempSortMode;

  @override
  void initState() {
    super.initState();
    _tempCategoryId = widget.initialCategoryId;
    _tempStockFilter = widget.initialStockFilter;
    _tempSortMode = widget.initialSortMode;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final categories = context.watch<CategoryProvider>().categories;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Filter Products',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _tempCategoryId = null;
                    _tempStockFilter = StockFilter.all;
                    _tempSortMode = SortMode.none;
                  });
                },
                child: const Text('Clear All'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        
        // Scrollable Content
        Expanded(
          child: ListView(
            controller: widget.scrollController,
            padding: const EdgeInsets.all(20),
            children: [
              // Categories
              _buildSectionTitle(context, 'Category'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _tempCategoryId == null,
                    onSelected: (selected) => setState(() => _tempCategoryId = null),
                  ),
                  ...categories.map((cat) => ChoiceChip(
                    label: Text(cat.name),
                    selected: _tempCategoryId == cat.id,
                    onSelected: (selected) => setState(() => _tempCategoryId = selected ? cat.id : null),
                  )),
                ],
              ),
              const SizedBox(height: 32),

              // Stock Status
              _buildSectionTitle(context, 'Stock Status'),
              const SizedBox(height: 12),
              SegmentedButton<StockFilter>(
                segments: const [
                  ButtonSegment(value: StockFilter.all, label: Text('All')),
                  ButtonSegment(value: StockFilter.inStock, label: Text('In Stock')),
                  ButtonSegment(value: StockFilter.outOfStock, label: Text('Out of Stock')),
                ],
                selected: {_tempStockFilter},
                onSelectionChanged: (set) => setState(() => _tempStockFilter = set.first),
              ),
              const SizedBox(height: 32),

              // Sorting
              _buildSectionTitle(context, 'Sort By'),
              const SizedBox(height: 8),
              RadioListTile<SortMode>(
                title: const Text('Default (Newest First)'),
                value: SortMode.none,
                groupValue: _tempSortMode,
                onChanged: (val) { if (val != null) setState(() => _tempSortMode = val); },
                contentPadding: EdgeInsets.zero,
              ),
              RadioListTile<SortMode>(
                title: const Text('Price Low → High'),
                value: SortMode.priceLowToHigh,
                groupValue: _tempSortMode,
                onChanged: (val) { if (val != null) setState(() => _tempSortMode = val); },
                contentPadding: EdgeInsets.zero,
              ),
              RadioListTile<SortMode>(
                title: const Text('Price High → Low'),
                value: SortMode.priceHighToLow,
                groupValue: _tempSortMode,
                onChanged: (val) { if (val != null) setState(() => _tempSortMode = val); },
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
        ),

        // Footer Actions
        Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton(
              onPressed: () => widget.onApply(_tempCategoryId, _tempStockFilter, _tempSortMode),
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Apply Filters', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.bold,
        color: Theme.of(context).colorScheme.primary,
        letterSpacing: 1.1,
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: colorScheme.surface.withValues(alpha: 0.8),
                              shape: BoxShape.circle,
                            ),
                            child: InkWell(
                              onTap: () => _edit(context),
                              child: Icon(Icons.edit_outlined, size: 16, color: colorScheme.primary),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: colorScheme.surface.withValues(alpha: 0.8),
                              shape: BoxShape.circle,
                            ),
                            child: InkWell(
                              onTap: () => _showDeleteConfirmation(context, product, provider, AppLocalizations.of(context)!), 
                              child: Icon(Icons.delete_outline, size: 16, color: colorScheme.error),
                            ),
                          ),
                        ],
                      ),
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
                  Text(
                    product.name,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '\$${product.price.toStringAsFixed(2)}', 
                          style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: product.stockQuantity == 0 
                                ? colorScheme.errorContainer 
                                : (product.stockQuantity < 10 
                                    ? Colors.orange.withValues(alpha: 0.2) 
                                    : colorScheme.primaryContainer),
                            borderRadius: BorderRadius.circular(6),
                            border: product.stockQuantity < 10 && product.stockQuantity > 0 
                                ? Border.all(color: Colors.orange.withValues(alpha: 0.5)) 
                                : null,
                          ),
                          child: Text(
                            product.stockQuantity == 0 
                                ? AppLocalizations.of(context)!.translate('out_of_stock')
                                : '${product.stockQuantity} ${AppLocalizations.of(context)!.translate('stock')}', 
                            style: TextStyle(
                              fontSize: 10, 
                              color: product.stockQuantity == 0 
                                  ? colorScheme.onErrorContainer 
                                  : (product.stockQuantity < 10 
                                      ? Colors.orange.shade900 
                                      : colorScheme.onPrimaryContainer), 
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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
                Text(
                  product.name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                Row(children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(6)), 
                      child: Text(catName, style: TextStyle(fontSize: 10, color: colorScheme.onSecondaryContainer, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), 
                      decoration: BoxDecoration(
                        color: product.stockQuantity == 0 
                            ? colorScheme.errorContainer 
                            : (product.stockQuantity < 10 
                                ? Colors.orange.withValues(alpha: 0.2) 
                                : colorScheme.primaryContainer), 
                        borderRadius: BorderRadius.circular(6),
                        border: product.stockQuantity < 10 && product.stockQuantity > 0 
                            ? Border.all(color: Colors.orange.withValues(alpha: 0.5)) 
                            : null,
                      ), 
                      child: Text(
                        product.stockQuantity == 0 
                            ? AppLocalizations.of(context)!.translate('out_of_stock')
                            : '${product.stockQuantity} ${AppLocalizations.of(context)!.translate('stock')}', 
                        style: TextStyle(
                          fontSize: 10, 
                          color: product.stockQuantity == 0 
                              ? colorScheme.onErrorContainer 
                              : (product.stockQuantity < 10 
                                  ? Colors.orange.shade900 
                                  : colorScheme.onPrimaryContainer), 
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              product.name,
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(AppLocalizations.of(ctx)!.translate('edit_product')),
              onTap: () {
                Navigator.pop(ctx);
                context.findAncestorStateOfType<_ProductListScreenState>()?._showProductDialog(context, allCategories, product: product);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error),
              title: Text(
                AppLocalizations.of(ctx)!.translate('delete'),
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _showDeleteConfirmation(context, product, provider, AppLocalizations.of(context)!);
              },
            ),
          ],
        ),
      ),
    );
  }
}

void _showDeleteConfirmation(BuildContext context, Product product, ProductProvider provider, AppLocalizations l10n) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.translate('delete')),
      content: Text(l10n.translate('delete_confirmation').replaceFirst('{name}', product.name)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.translate('cancel'))),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
          onPressed: () {
            provider.deleteProduct(product.id);
            Navigator.pop(ctx);
          },
          child: Text(l10n.translate('delete')),
        ),
      ],
    ),
  );
}
