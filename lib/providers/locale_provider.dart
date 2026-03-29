import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class LocaleProvider with ChangeNotifier {
  late Box _settingsBox;
  Locale _locale = const Locale('en');

  LocaleProvider() {
    _settingsBox = Hive.box('settings');
    final langCode = _settingsBox.get('languageCode', defaultValue: 'en');
    _locale = Locale(langCode);
  }

  Locale get locale => _locale;

  void setLocale(Locale locale) {
    if (!['en', 'my'].contains(locale.languageCode)) return;
    _locale = locale;
    _settingsBox.put('languageCode', locale.languageCode);
    notifyListeners();
  }

  void toggleLocale() {
    if (_locale.languageCode == 'en') {
      setLocale(const Locale('my'));
    } else {
      setLocale(const Locale('en'));
    }
  }
}
