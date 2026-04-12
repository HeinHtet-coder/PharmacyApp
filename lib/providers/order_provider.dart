import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/order.dart';
import '../models/category.dart';
import 'product_provider.dart';

class OrderProvider with ChangeNotifier {
  final Box<Order> _orderBox = Hive.box<Order>('orders');
  final ProductProvider productProvider;

  OrderProvider({required this.productProvider});

  List<Order> get orders => _orderBox.values.toList()..sort((a, b) => b.date.compareTo(a.date));

  Future<List<String>> createOrder(String staffId, List<OrderItem> items, double total) async {
    // 1. Final Stock Validation
    for (final item in items) {
      final product = productProvider.products.where((p) => p.id == item.productId).firstOrNull;
      if (product == null || product.stockQuantity < item.quantity) {
        throw Exception('Insufficient stock for ${item.productName}');
      }
    }

    // Snapshot costPrice from products into OrderItems before saving
    final enrichedItems = items.map((item) {
      final product = productProvider.products.where((p) => p.id == item.productId).firstOrNull;
      return OrderItem(
        productId: item.productId,
        productName: item.productName,
        price: item.price,
        quantity: item.quantity,
        costPrice: product?.costPrice,
      );
    }).toList();

    final order = Order(
      id: const Uuid().v4(),
      date: DateTime.now(),
      staffId: staffId,
      items: enrichedItems,
      totalAmount: total,
    );

    await _orderBox.put(order.id, order);

    final List<String> lowStockProducts = [];

    // 2. Deduct stock for each product
    for (final item in items) {
      try {
        final product = productProvider.products.firstWhere((p) => p.id == item.productId);
        final newStock = product.stockQuantity - item.quantity;
        
        await productProvider.updateProduct(
          product.id,
          product.categoryId,
          product.name,
          product.price,
          newStock,
          imagePath: product.imagePath,
          description: product.description ?? '',
          barcode: product.barcode,
          costPrice: product.costPrice,
        );

        if (newStock < 10) {
          lowStockProducts.add(product.name);
        }
      } catch (e) {
        // Handle unexpected missing product
      }
    }

    notifyListeners();
    return lowStockProducts;
  }

  Future<void> deleteOrder(String orderId) async {
    final order = _orderBox.get(orderId);
    if (order == null) return;

    // Restore stock
    for (final item in order.items) {
      try {
        final product = productProvider.products.firstWhere((p) => p.id == item.productId);
        await productProvider.updateProduct(
          product.id,
          product.categoryId,
          product.name,
          product.price,
          product.stockQuantity + item.quantity,
          imagePath: product.imagePath,
          description: product.description ?? '',
          barcode: product.barcode,
          costPrice: product.costPrice,
        );
      } catch (_) {}
    }

    await _orderBox.delete(orderId);
    notifyListeners();
  }

  // Analytics Helpers
  double get totalSales => _orderBox.values.fold(0, (sum, order) => sum + order.totalAmount);

  double get totalProfit => _orderBox.values.fold(
    0.0,
    (sum, order) => sum + order.items.fold(0.0, (s, item) => s + item.profit),
  );
  
  double get todaySales {
    final today = DateTime.now();
    return _orderBox.values.where((o) => _isSameDay(o.date, today)).fold(0, (sum, o) => sum + o.totalAmount);
  }

  double getFilteredProfit(int days) {
    final now = DateTime.now();
    final threshold = days == 0
        ? DateTime.fromMillisecondsSinceEpoch(0)
        : DateTime(now.year, now.month, now.day).subtract(Duration(days: days - 1));
    return _orderBox.values
        .where((o) => o.date.isAfter(threshold))
        .fold(0.0, (sum, order) => sum + order.items.fold(0.0, (s, item) => s + item.profit));
  }

  Map<String, double> getSalesByCategory(List<Category> categories) {
    return getFilteredSalesByCategory(categories, 0); // Default to all time to maintain compatibility
  }

  double getFilteredSales(int days) {
    if (days == 0) return totalSales;
    final now = DateTime.now();
    final threshold = DateTime(now.year, now.month, now.day).subtract(Duration(days: days - 1));
    return _orderBox.values.where((o) => o.date.isAfter(threshold)).fold(0, (sum, o) => sum + o.totalAmount);
  }

  Map<String, double> getFilteredSalesByCategory(List<Category> categories, int days) {
    final Map<String, double> data = {};
    for (final cat in categories) {
      data[cat.name] = 0.0;
    }

    final now = DateTime.now();
    final threshold = days == 0 
        ? DateTime.fromMillisecondsSinceEpoch(0) 
        : DateTime(now.year, now.month, now.day).subtract(Duration(days: days - 1));

    for (final order in _orderBox.values.where((o) => o.date.isAfter(threshold))) {
      for (final item in order.items) {
        final product = productProvider.products.where((p) => p.id == item.productId).firstOrNull;
        if (product != null) {
          final cat = categories.where((c) => c.id == product.categoryId).firstOrNull;
          if (cat != null) {
            data[cat.name] = (data[cat.name] ?? 0.0) + (item.price * item.quantity);
          }
        }
      }
    }
    return data;
  }

  Map<DateTime, double> getDailySalesForLast7Days() {
    final Map<DateTime, double> data = {};
    final now = DateTime.now();
    for (int i = 6; i >= 0; i--) {
      final date = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final total = _orderBox.values
          .where((o) => _isSameDay(o.date, date))
          .fold(0.0, (sum, o) => sum + o.totalAmount);
      data[date] = total;
    }
    return data;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
