import 'package:flutter/material.dart';

/// App-wide light/dark appearance — defaults to light so the UI is not
/// forced to follow the OS theme. Settings → Appearance toggles this.
class ThemeModeController extends ChangeNotifier {
  ThemeModeController._();

  static final ThemeModeController instance = ThemeModeController._();

  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode => _themeMode == ThemeMode.dark;

  String get appearanceLabel => isDarkMode ? 'Dark' : 'Light';

  void setDarkMode(bool enabled) {
    setThemeMode(enabled ? ThemeMode.dark : ThemeMode.light);
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  void toggleDarkMode() {
    setDarkMode(!isDarkMode);
  }
}
