import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/product_provider.dart';
import '../providers/category_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/order_provider.dart';
import '../providers/auth_provider.dart';
import '../services/print_service.dart';
import '../utils/app_localizations.dart';
import '../providers/locale_provider.dart';
import '../providers/theme_provider.dart';
import '../models/product.dart';

class POSScreen extends StatefulWidget {
  const POSScreen({super.key});

  @override
  State<POSScreen> createState() => _POSScreenState();
}

class _POSScreenState extends State<POSScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategoryId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    setState(() => _searchQuery = val);
    
    // Barcode scanner integration intercept
    final products = context.read<ProductProvider>().products;
    final matchedProduct = products.where((p) => p.barcode != null && p.barcode == val).firstOrNull;
    
    if (matchedProduct != null) {
      if (matchedProduct.stockQuantity > 0) {
        context.read<CartProvider>().addItem(matchedProduct);
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Scanned: ${matchedProduct.name} (x1)'), duration: const Duration(seconds: 1), behavior: SnackBarBehavior.floating),
        );
      } else {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Out of stock: ${matchedProduct.name}'), backgroundColor: Colors.red.shade700, duration: const Duration(seconds: 2), behavior: SnackBarBehavior.floating),
        );
      }
      
      // Instantly wipe the field for the next scanner stroke
      setState(() => _searchQuery = '');
      _searchController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeProvider = context.watch<LocaleProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final authProvider = context.watch<AuthProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final isDesktop = MediaQuery.of(context).size.width > 900;
    final isMobile = !isDesktop;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.translate('pos')),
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
          if (!isDesktop)
            Consumer<CartProvider>(
              builder: (context, cart, _) => Badge(
                label: Text(cart.itemCount.toString()),
                isLabelVisible: cart.itemCount > 0,
                child: IconButton(
                  icon: const Icon(Icons.shopping_cart_outlined),
                  onPressed: () => _showCartDrawer(context),
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        children: [
          // Product Selection Area
          Expanded(
            flex: 3,
            child: Column(
              children: [
                _buildFilterBar(context, l10n),
                Expanded(child: _buildProductGrid(context, l10n)),
              ],
            ),
          ),
          // Cart Sidebar (Desktop only)
          if (isDesktop)
            Container(
              width: 350,
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: colorScheme.outlineVariant, width: 0.5)),
                color: colorScheme.surfaceContainerLow,
              ),
              child: _CartSidebar(onCheckout: () => _processCheckout(context)),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(BuildContext context, AppLocalizations l10n) {
    final categories = context.watch<CategoryProvider>().categories;

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            autofocus: false,
            decoration: InputDecoration(
              hintText: l10n.translate('search'),
              prefixIcon: const Icon(Icons.search),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _selectedCategoryId == null,
                  onSelected: (_) => setState(() => _selectedCategoryId = null),
                ),
                ...categories.map((cat) => Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: FilterChip(
                    label: Text(cat.name),
                    selected: _selectedCategoryId == cat.id,
                    onSelected: (selected) => setState(() => _selectedCategoryId = selected ? cat.id : null),
                  ),
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductGrid(BuildContext context, AppLocalizations l10n) {
    final products = context.watch<ProductProvider>().products.where((p) {
      final query = _searchQuery.toLowerCase();
      final matchesName = p.name.toLowerCase().contains(query);
      final matchesDescription = p.description?.toLowerCase().contains(query) ?? false;
      final matchesSearch = matchesName || matchesDescription;
      
      final matchesCategory = _selectedCategoryId == null || p.categoryId == _selectedCategoryId;
      return matchesSearch && matchesCategory && p.stockQuantity > 0;
    }).toList();

    if (products.isEmpty) {
      return Center(child: Text(l10n.translate('no_products_found')));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 200,
        childAspectRatio: 0.7,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return _ProductCard(product: product);
      },
    );
  }

  void _showCartDrawer(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 1.0,
        expand: false,
        builder: (_, scrollController) => _CartSidebar(onCheckout: () => _processCheckout(context)),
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

  Future<void> _processCheckout(BuildContext context) async {
    final cart = context.read<CartProvider>();
    final orderProvider = context.read<OrderProvider>();
    final authProvider = context.read<AuthProvider>();
    final l10n = AppLocalizations.of(context)!;

    final staffId = authProvider.currentUser!.id;
    final items = cart.items.values.toList();
    final total = cart.totalAmount;

    try {
      final lowStockProducts = await orderProvider.createOrder(staffId, items, total);
      cart.clear();

      if (context.mounted) {
        if (MediaQuery.of(context).size.width <= 900) Navigator.pop(context); // Close sheet on mobile
        
        final newOrder = orderProvider.orders.first; // The one we just created
        final staffName = authProvider.currentUser?.name ?? 'Unknown';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.translate('sale_completed')),
            backgroundColor: Colors.teal,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: l10n.translate('print_receipt'),
              textColor: Colors.white,
              onPressed: () => PrintService.printReceipt(
                order: newOrder,
                staffName: staffName,
              ),
            ),
          ),
        );

        if (lowStockProducts.isNotEmpty) {
          _showLowStockAlert(context, lowStockProducts, l10n);
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showLowStockAlert(BuildContext context, List<String> products, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 48),
        title: Text(l10n.translate('low_stock_alert')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.locale.languageCode == 'my' 
              ? 'အောက်ပါကုန်ပစ္စည်းများသည် လက်ကျန်နည်းနေပါသည် (၁၀ ခုအောက်):' 
              : 'The following items are running low on stock (below 10):'),
            const SizedBox(height: 12),
            ...products.map((p) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  const Icon(Icons.circle, size: 8, color: Colors.orange),
                  const SizedBox(width: 8),
                  Expanded(child: Text(p, style: const TextStyle(fontWeight: FontWeight.bold))),
                ],
              ),
            )),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.locale.languageCode == 'my' ? 'သိပြီ' : 'Acknowledge'),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          final cart = context.read<CartProvider>();
          if (cart.canAddItem(product)) {
            cart.addItem(product);
          } else {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${product.name} - ${l10n.translate('stock')} limit reached'),
                backgroundColor: colorScheme.error,
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 1),
              ),
            );
          }
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: colorScheme.surfaceContainerHighest,
                    child: product.imagePath != null
                        ? Image.file(File(product.imagePath!), fit: BoxFit.cover)
                        : Icon(Icons.medication_outlined, size: 48, color: colorScheme.outlineVariant),
                  ),
                  if (product.stockQuantity <= 0)
                    Container(
                      color: Colors.black45,
                      child: const Center(
                        child: Text(
                          'OUT OF STOCK',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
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
                  Text(
                    product.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text('\$${product.price.toStringAsFixed(2)}', style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${l10n.translate('stock')}: ${product.stockQuantity}', 
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: product.stockQuantity < 5 ? colorScheme.error : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartSidebar extends StatelessWidget {
  final VoidCallback onCheckout;
  const _CartSidebar({required this.onCheckout});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final productProvider = context.watch<ProductProvider>();
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const Icon(Icons.shopping_cart_checkout),
              const SizedBox(width: 12),
              Text(l10n.translate('cart'), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const Spacer(),
              if (cart.items.isNotEmpty)
                TextButton(onPressed: cart.clear, child: const Text('Clear')),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: cart.items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.shopping_basket_outlined, size: 64, color: colorScheme.outlineVariant),
                      const SizedBox(height: 16),
                      Text(l10n.translate('empty_cart'), style: TextStyle(color: colorScheme.outline)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: cart.items.length,
                  itemBuilder: (context, index) {
                    final item = cart.items.values.toList()[index];
                    final product = productProvider.products.where((p) => p.id == item.productId).firstOrNull;
                    
                    return ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 40, height: 40,
                          color: colorScheme.surfaceContainerHighest,
                          child: product?.imagePath != null
                              ? Image.file(File(product!.imagePath!), fit: BoxFit.cover)
                              : Icon(Icons.medication_outlined, size: 20, color: colorScheme.outlineVariant),
                        ),
                      ),
                      title: Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      subtitle: Text('\$${item.price.toStringAsFixed(2)} x ${item.quantity}', style: const TextStyle(fontSize: 11)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline, size: 18),
                            onPressed: () => cart.removeSingleItem(item.productId),
                          ),
                          Text(item.quantity.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline, size: 18),
                            onPressed: (product != null && cart.canAddItem(product)) 
                              ? () => cart.addItem(product)
                              : null,
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const Divider(height: 1),
        Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l10n.translate('total'), style: Theme.of(context).textTheme.titleMedium),
                  Text('\$${cart.totalAmount.toStringAsFixed(2)}', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.primary)),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: cart.items.isEmpty ? null : onCheckout,
                  child: Text(l10n.translate('checkout')),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
