import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

class ThemeProvider with ChangeNotifier {
  static const _boxName = 'settings';
  static const _key = 'themeMode';
  
  ThemeMode _themeMode = ThemeMode.light;

  ThemeProvider() {
    _loadFromHive();
  }

  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode => _themeMode == ThemeMode.dark;

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    _saveToHive();
    notifyListeners();
  }

  void _loadFromHive() {
    final box = Hive.box(_boxName);
    final modeIndex = box.get(_key, defaultValue: 0);
    _themeMode = ThemeMode.values[modeIndex];
    notifyListeners();
  }

  void _saveToHive() {
    final box = Hive.box(_boxName);
    box.put(_key, _themeMode.index);
  }
}
