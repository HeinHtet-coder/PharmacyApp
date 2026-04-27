import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

class ThemeProvider with ChangeNotifier {
  static const _boxName = 'settings';
  static const _key = 'themeMode';
  static const _colorKey = 'seedColor';
  
  ThemeMode _themeMode = ThemeMode.light;
  Color _seedColor = const Color(0xFF00796B); // Default Teal

  ThemeProvider() {
    _loadFromHive();
  }

  ThemeMode get themeMode => _themeMode;
  Color get seedColor => _seedColor;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    _saveToHive();
    notifyListeners();
  }

  void setSeedColor(Color color) {
    _seedColor = color;
    _saveToHive();
    notifyListeners();
  }

  void _loadFromHive() {
    final box = Hive.box(_boxName);
    
    // Load theme mode
    final modeIndex = box.get(_key, defaultValue: 0);
    _themeMode = ThemeMode.values[modeIndex];
    
    // Load seed color
    final colorValue = box.get(_colorKey, defaultValue: const Color(0xFF00796B).value);
    _seedColor = Color(colorValue);
    
    notifyListeners();
  }

  void _saveToHive() {
    final box = Hive.box(_boxName);
    box.put(_key, _themeMode.index);
    box.put(_colorKey, _seedColor.value);
  }
}
