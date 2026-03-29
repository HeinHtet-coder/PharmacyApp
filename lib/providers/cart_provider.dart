import 'package:flutter/material.dart';
import '../models/product.dart';
import '../models/order.dart';

class CartProvider with ChangeNotifier {
  final Map<String, OrderItem> _items = {};

  Map<String, OrderItem> get items => {..._items};

  int get itemCount => _items.length;

  double get totalAmount {
    var total = 0.0;
    _items.forEach((key, orderItem) {
      total += orderItem.price * orderItem.quantity;
    });
    return total;
  }

  bool canAddItem(Product product) {
    if (!_items.containsKey(product.id)) {
      return product.stockQuantity > 0;
    }
    return _items[product.id]!.quantity < product.stockQuantity;
  }

  void addItem(Product product) {
    if (_items.containsKey(product.id)) {
      final existing = _items[product.id]!;
      if (existing.quantity >= product.stockQuantity) return;

      _items.update(
        product.id,
        (existing) => OrderItem(
          productId: existing.productId,
          productName: existing.productName,
          price: existing.price,
          quantity: existing.quantity + 1,
        ),
      );
    } else {
      if (product.stockQuantity <= 0) return;
      _items.putIfAbsent(
        product.id,
        () => OrderItem(
          productId: product.id,
          productName: product.name,
          price: product.price,
          quantity: 1,
        ),
      );
    }
    notifyListeners();
  }

  void removeSingleItem(String productId) {
    if (!_items.containsKey(productId)) return;

    if (_items[productId]!.quantity > 1) {
      _items.update(
        productId,
        (existing) => OrderItem(
          productId: existing.productId,
          productName: existing.productName,
          price: existing.price,
          quantity: existing.quantity - 1,
        ),
      );
    } else {
      _items.remove(productId);
    }
    notifyListeners();
  }

  void removeItem(String productId) {
    _items.remove(productId);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
