import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppThemeController extends ValueNotifier<ThemeMode> {
  static const String themePreferenceKey = 'admin_theme_mode';

  final SharedPreferences? _prefs;

  AppThemeController({
    ThemeMode initialMode = ThemeMode.light,
    SharedPreferences? prefs,
  })  : _prefs = prefs,
        super(initialMode);

  bool get isDarkMode => value == ThemeMode.dark;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ?? await SharedPreferences.getInstance();
  }

  /// Khôi phục cấu hình ThemeMode đã lưu từ SharedPreferences
  static Future<ThemeMode> loadSavedThemeMode({SharedPreferences? prefs}) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    final savedMode = p.getString(themePreferenceKey);
    if (savedMode == 'dark') {
      return ThemeMode.dark;
    }
    return ThemeMode.light;
  }

  /// Thiết lập chế độ giao diện và lưu vào bộ nhớ
  Future<void> setThemeMode(ThemeMode mode) async {
    if (value == mode) return;
    value = mode;
    final prefs = await _getPrefs();
    await prefs.setString(
      themePreferenceKey,
      mode == ThemeMode.dark ? 'dark' : 'light',
    );
  }

  /// Chuyển đổi qua lại giữa Light Mode và Dark Mode
  Future<void> toggleTheme() async {
    final nextMode = isDarkMode ? ThemeMode.light : ThemeMode.dark;
    await setThemeMode(nextMode);
  }
}
