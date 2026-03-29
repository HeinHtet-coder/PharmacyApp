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

  Future<void> createOrder(String staffId, List<OrderItem> items, double total) async {
    // 1. Final Stock Validation
    for (final item in items) {
      final product = productProvider.products.where((p) => p.id == item.productId).firstOrNull;
      if (product == null || product.stockQuantity < item.quantity) {
        throw Exception('Insufficient stock for ${item.productName}');
      }
    }

    final order = Order(
      id: const Uuid().v4(),
      date: DateTime.now(),
      staffId: staffId,
      items: items,
      totalAmount: total,
    );

    await _orderBox.put(order.id, order);

    // 2. Deduct stock for each product
    for (final item in items) {
      try {
        final product = productProvider.products.firstWhere((p) => p.id == item.productId);
        await productProvider.updateProduct(
          product.id,
          product.categoryId,
          product.name,
          product.price,
          product.stockQuantity - item.quantity,
          imagePath: product.imagePath,
        );
      } catch (e) {
        // Handle unexpected missing product
      }
    }

    notifyListeners();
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
        );
      } catch (_) {}
    }

    await _orderBox.delete(orderId);
    notifyListeners();
  }

  // Analytics Helpers
  double get totalSales => _orderBox.values.fold(0, (sum, order) => sum + order.totalAmount);
  
  double get todaySales {
    final today = DateTime.now();
    return _orderBox.values.where((o) => _isSameDay(o.date, today)).fold(0, (sum, o) => sum + o.totalAmount);
  }

  Map<String, double> getSalesByCategory(List<Category> categories) {
    final Map<String, double> data = {};
    for (final cat in categories) {
      data[cat.name] = 0.0;
    }

    // We need to match OrderItems back to products to find their category
    // Note: This is an approximation if products were deleted
    for (final order in _orderBox.values) {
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
