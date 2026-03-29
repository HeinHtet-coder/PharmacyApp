import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../models/category.dart';
import 'package:uuid/uuid.dart';

class CategoryProvider with ChangeNotifier {
  final Box<Category> _categoryBox = Hive.box<Category>('categories');

  List<Category> get categories => _categoryBox.values.toList();

  Category? getCategoryById(String id) {
    try {
      return _categoryBox.values.firstWhere((cat) => cat.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<void> addCategory(String name, String description) async {
    final newCategory = Category(
      id: const Uuid().v4(),
      name: name,
      description: description,
    );
    await _categoryBox.put(newCategory.id, newCategory);
    notifyListeners();
  }

  Future<void> updateCategory(String id, String name, String description) async {
    final category = getCategoryById(id);
    if (category != null) {
      category.name = name;
      category.description = description;
      await category.save();
      notifyListeners();
    }
  }

  Future<void> deleteCategory(String id) async {
    await _categoryBox.delete(id);
    notifyListeners();
  }
}
