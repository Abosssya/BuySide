import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _themeKey = 'is_dark_mode';

  final SharedPreferences _prefs;
  bool _isDark;

  ThemeProvider(this._prefs, {required bool initialIsDark})
      : _isDark = initialIsDark;

  bool get isDark => _isDark;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;

  /// Pre-loaded in main() before runApp() so the app opens with no theme flicker.
  static bool loadInitialIsDark(SharedPreferences prefs) {
    return prefs.getBool(_themeKey) ?? true;
  }

  Future<void> toggleTheme() async {
    _isDark = !_isDark;
    notifyListeners();
    await _prefs.setBool(_themeKey, _isDark);
  }

  Future<void> setDark(bool value) async {
    if (_isDark == value) return;
    _isDark = value;
    notifyListeners();
    await _prefs.setBool(_themeKey, _isDark);
  }
}