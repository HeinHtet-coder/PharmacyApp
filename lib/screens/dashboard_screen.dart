import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../providers/category_provider.dart';
import '../providers/product_provider.dart';
import '../providers/staff_provider.dart';
import '../providers/order_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/theme_provider.dart';
import '../services/export_service.dart';
import '../utils/app_localizations.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _exporting = false;
  int _selectedFilterDays = 0; // 0 = all time, 1 = today, 7 = week, 30 = month, -1 = custom
  DateTimeRange? _selectedCustomRange;

  Future<void> _exportToExcel() async {
// ... preserving existing method ...
    setState(() => _exporting = true);
    try {
      final categories = context.read<CategoryProvider>().categories;
      final products = context.read<ProductProvider>().products;
      final staff = context.read<StaffProvider>().staff;
      final orders = context.read<OrderProvider>().orders;
      final currentUser = context.read<AuthProvider>().currentUser;
      final isAdmin = currentUser?.role == 'Admin';

      final path = await ExportService.exportAll(
        categories: categories,
        products: products,
        staff: staff,
        orders: orders,
        showStaff: isAdmin,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Exported successfully!\n$path'),
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'OK',
            textColor: Colors.white,
            onPressed: () {},
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: $e'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final orderProvider = context.watch<OrderProvider>();
    final categoryProvider = context.watch<CategoryProvider>();
    final productProvider = context.watch<ProductProvider>();
    final authProvider = context.watch<AuthProvider>();
    final localeProvider = context.watch<LocaleProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    final categories = categoryProvider.categories;
    final categorySales = orderProvider.getFilteredSalesByCategory(
      categories, 
      days: _selectedFilterDays == -1 ? null : _selectedFilterDays,
      range: _selectedFilterDays == -1 ? _selectedCustomRange : null,
    );
    final isMobile = MediaQuery.of(context).size.width <= 900;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.translate('dashboard')),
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
          PopupMenuButton<int>(
            icon: Icon(Icons.calendar_month_outlined, color: colorScheme.primary),
            tooltip: l10n.translate('custom_range'),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onSelected: (val) async {
              if (val == -1) {
                final picked = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2023),
                  lastDate: DateTime.now(),
                  initialDateRange: _selectedCustomRange,
                );
                if (picked != null) {
                  setState(() {
                    _selectedFilterDays = -1;
                    _selectedCustomRange = picked;
                  });
                }
              } else {
                setState(() {
                  _selectedFilterDays = val;
                  _selectedCustomRange = null;
                });
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(value: 0, child: Text(l10n.translate('all_time'))),
              PopupMenuItem(value: 1, child: Text(l10n.translate('today'))),
              PopupMenuItem(value: 7, child: Text(l10n.translate('last_7_days'))),
              PopupMenuItem(value: 30, child: Text(l10n.translate('last_30_days'))),
              const PopupMenuDivider(),
              PopupMenuItem(value: -1, child: Text(l10n.translate('custom_range'))),
            ],
          ),
          if (!_exporting)
            IconButton(
              onPressed: _exportToExcel,
              icon: const Icon(Icons.download_rounded),
              tooltip: l10n.translate('export_excel'),
            )
          else
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.translate('sales_overview'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  _selectedFilterDays == -1 
                    ? (_selectedCustomRange != null 
                        ? '${DateFormat('MMM d, y').format(_selectedCustomRange!.start)} - ${DateFormat('MMM d, y').format(_selectedCustomRange!.end)}'
                        : l10n.translate('custom_range'))
                    : l10n.translate(_selectedFilterDays == 0 ? 'all_time' : (_selectedFilterDays == 1 ? 'today' : (_selectedFilterDays == 7 ? 'last_7_days' : 'last_30_days'))),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colorScheme.secondary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                _buildStatCard(
                  context,
                  title: 'Filtered Revenue',
                  value: '\$${orderProvider.getFilteredSales(
                    days: _selectedFilterDays == -1 ? null : _selectedFilterDays,
                    range: _selectedFilterDays == -1 ? _selectedCustomRange : null,
                  ).toStringAsFixed(0)}',
                  icon: Icons.payments_outlined,
                  color: Colors.blue,
                ),
                _buildStatCard(
                  context,
                  title: l10n.translate('today_sales'),
                  value: '\$${orderProvider.todaySales.toStringAsFixed(0)}',
                  icon: Icons.today_outlined,
                  color: Colors.teal,
                ),
                _buildStatCard(
                  context,
                  title: l10n.translate('products'),
                  value: productProvider.products.length.toString(),
                  icon: Icons.inventory_2_outlined,
                  color: Colors.orange,
                ),
                if (authProvider.isAdmin)
                  _buildStatCard(
                    context,
                    title: 'Profit',
                    value: '\$${orderProvider.getFilteredProfit(
                      days: _selectedFilterDays == -1 ? null : _selectedFilterDays,
                      range: _selectedFilterDays == -1 ? _selectedCustomRange : null,
                    ).toStringAsFixed(0)}',
                    icon: Icons.trending_up_rounded,
                    color: Colors.green,
                  ),
              ],
            ),
            const SizedBox(height: 32),
            
            // Charts Section
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 800;
                return Flex(
                  direction: isWide ? Axis.horizontal : Axis.vertical,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Weekly Sales Chart
                    Expanded(
                      flex: isWide ? 1 : 0,
                      child: _ChartCard(
                        title: l10n.translate('weekly_sales_chart'),
                        child: _SalesChart(data: orderProvider.getDailySalesForLast7Days()),
                      ),
                    ),
                    if (isWide) const SizedBox(width: 16),
                    if (!isWide) const SizedBox(height: 16),
                    // Category Sales Chart
                    Expanded(
                      flex: isWide ? 1 : 0,
                      child: _ChartCard(
                        title: l10n.translate('sales_by_category'),
                        child: _CategoryDonutChart(data: categorySales),
                      ),
                    ),
                  ],
                );
              },
            ),
            
            const SizedBox(height: 32),
            
            // Export Card
            Card(
              elevation: 0,
              color: colorScheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(Icons.table_chart_outlined, color: colorScheme.onPrimaryContainer),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.translate('export_excel'), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                          Text(
                            'Generate reports for your inventory and staff.',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colorScheme.outline),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: _exporting ? null : _exportToExcel,
                      child: Text(_exporting ? '...' : l10n.translate('export_excel')),
                    ),
                  ],
                ),
              ),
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

  Widget _buildStatCard(BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Container(
        width: 180,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(height: 16),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: color.withValues(alpha: 0.9),
              ),
            ),
            Text(
              title,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _ChartCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colorScheme.outlineVariant, width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 32),
            SizedBox(
              height: 250,
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

class _SalesChart extends StatelessWidget {
  final Map<DateTime, double> data;

  const _SalesChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final sortedDates = data.keys.toList()..sort();
    
    if (data.isEmpty) return const Center(child: Text('No data available'));

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= sortedDates.length) return const SizedBox();
                final date = sortedDates[index];
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    DateFormat('E').format(date),
                    style: TextStyle(
                      color: colorScheme.outline,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(sortedDates.length, (i) {
              return FlSpot(i.toDouble(), data[sortedDates[i]]!);
            }),
            isCurved: true,
            color: colorScheme.primary,
            barWidth: 4,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  colorScheme.primary.withValues(alpha: 0.3),
                  colorScheme.primary.withValues(alpha: 0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (touchedSpot) => colorScheme.surfaceContainerHigh,
            getTooltipItems: (spots) {
              return spots.map((spot) {
                return LineTooltipItem(
                  '\$${spot.y.toStringAsFixed(2)}',
                  TextStyle(color: colorScheme.onSurface, fontWeight: FontWeight.bold),
                );
              }).toList();
            },
          ),
        ),
      ),
    );
  }
}

class _CategoryDonutChart extends StatefulWidget {
  final Map<String, double> data;

  const _CategoryDonutChart({required this.data});

  @override
  State<_CategoryDonutChart> createState() => _CategoryDonutChartState();
}

class _CategoryDonutChartState extends State<_CategoryDonutChart> {
  int touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    if (widget.data.values.every((v) => v == 0)) {
      return const Center(child: Text('No sales data available'));
    }

    final entries = widget.data.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top5 = entries.take(5).toList();

    final colors = [
      Colors.blue,
      Colors.orange,
      Colors.purple,
      Colors.green,
      Colors.red,
    ];

    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (FlTouchEvent event, pieTouchResponse) {
                  setState(() {
                    if (!event.isInterestedForInteractions || pieTouchResponse == null || pieTouchResponse.touchedSection == null) {
                      touchedIndex = -1;
                      return;
                    }
                    touchedIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                  });
                },
              ),
              borderData: FlBorderData(show: false),
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: List.generate(top5.length, (i) {
                final isTouched = i == touchedIndex;
                final radius = isTouched ? 60.0 : 50.0;
                final value = top5[i].value;
                return PieChartSectionData(
                  color: colors[i % colors.length],
                  value: value,
                  title: isTouched ? '\$${value.toStringAsFixed(0)}' : '',
                  radius: radius,
                  titleStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                );
              }),
            ),
          ),
        ),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(top5.length, (i) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                children: [
                  Container(width: 12, height: 12, decoration: BoxDecoration(color: colors[i % colors.length], shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Text(
                    top5[i].key.length > 12 ? '${top5[i].key.substring(0, 10)}...' : top5[i].key,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: touchedIndex == i ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}

