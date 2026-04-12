import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../models/product.dart';
import 'package:uuid/uuid.dart';

class ProductProvider with ChangeNotifier {
  final Box<Product> _productBox = Hive.box<Product>('products');

  List<Product> get products => _productBox.values.toList();

  List<Product> getProductsByCategory(String categoryId) {
    return _productBox.values.where((p) => p.categoryId == categoryId).toList();
  }

  Future<String?> _saveImage(String? originalPath) async {
    if (originalPath == null) return null;
    
    // If it's already in the app's directory, don't copy again
    final appDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(appDir.path, 'product_images'));
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    if (p.isWithin(imagesDir.path, originalPath)) {
      return originalPath;
    }

    final fileName = '${DateTime.now().millisecondsSinceEpoch}${p.extension(originalPath)}';
    final newPath = p.join(imagesDir.path, fileName);
    
    await File(originalPath).copy(newPath);
    return newPath;
  }

  Future<void> addProduct(String categoryId, String name, double price, int stockQuantity, {String? imagePath, String description = '', String? barcode, double? costPrice}) async {
    final savedPath = await _saveImage(imagePath);
    
    final newProduct = Product(
      id: const Uuid().v4(),
      categoryId: categoryId,
      name: name,
      price: price,
      stockQuantity: stockQuantity,
      imagePath: savedPath,
      description: description,
      barcode: barcode,
      costPrice: costPrice,
    );
    await _productBox.put(newProduct.id, newProduct);
    notifyListeners();
  }

  Future<void> updateProduct(String id, String categoryId, String name, double price, int stockQuantity, {String? imagePath, String description = '', String? barcode, double? costPrice}) async {
    try {
      final product = _productBox.values.firstWhere((p) => p.id == id);
      
      String? finalImagePath = product.imagePath;
      if (imagePath != product.imagePath) {
        finalImagePath = await _saveImage(imagePath);
      }
      
      product.categoryId = categoryId;
      product.name = name;
      product.price = price;
      product.stockQuantity = stockQuantity;
      product.imagePath = finalImagePath;
      product.description = description;
      product.barcode = barcode;
      product.costPrice = costPrice;
      
      await product.save();
      notifyListeners();
    } catch (e) {
      // Product not found
    }
  }

  Future<void> deleteProduct(String id) async {
    final product = _productBox.get(id);
    if (product?.imagePath != null) {
      try {
        final file = File(product!.imagePath!);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (e) {
        // Ignore file delete errors
      }
    }
    await _productBox.delete(id);
    notifyListeners();
  }
}
