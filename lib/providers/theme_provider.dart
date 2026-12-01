import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ════════════════════════════════════════════════════════════════════════════
/// مزود الثيم والمظهر العام للتطبيق (Theme & Appearance Provider)
/// يدعم: الوضع النهاري (Light)، الوضع الليلي (Dark)، والتلقائي حسب النظام (System)
/// ════════════════════════════════════════════════════════════════════════════
class ThemeProvider extends ChangeNotifier {
  static const String _themeModeKey = 'app_theme_mode';
  static const String _legacyDarkModeKey = 'darkMode';

  ThemeMode _themeMode = ThemeMode.system;
  bool _isInitialized = false;

  ThemeMode get themeMode => _themeMode;
  bool get isInitialized => _isInitialized;

  bool get isLight => _themeMode == ThemeMode.light;
  bool get isDark => _themeMode == ThemeMode.dark;
  bool get isSystem => _themeMode == ThemeMode.system;

  String get themeModeNameArabic {
    switch (_themeMode) {
      case ThemeMode.light:
        return 'الوضع النهاري';
      case ThemeMode.dark:
        return 'الوضع الليلي';
      case ThemeMode.system:
        return 'تلقائي (حسب إعدادات النظام)';
    }
  }

  /// هل التطبيق حالياً في الوضع الداكن (مع مراعاة سطوع النظام عند الوضع التلقائي)
  bool isDarkModeActive(BuildContext context) {
    if (_themeMode == ThemeMode.dark) return true;
    if (_themeMode == ThemeMode.light) return false;
    return MediaQuery.platformBrightnessOf(context) == Brightness.dark;
  }

  /// تهيئة وتحميل الثيم المحفوظ
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString(_themeModeKey);

      if (savedMode != null) {
        switch (savedMode) {
          case 'light':
            _themeMode = ThemeMode.light;
            break;
          case 'dark':
            _themeMode = ThemeMode.dark;
            break;
          case 'system':
          default:
            _themeMode = ThemeMode.system;
            break;
        }
      } else {
        // فحص المفتاح القديم إن وجد
        final legacyDark = prefs.getBool(_legacyDarkModeKey);
        if (legacyDark != null) {
          _themeMode = legacyDark ? ThemeMode.dark : ThemeMode.light;
        } else {
          _themeMode = ThemeMode.system;
        }
      }
    } catch (e) {
      debugPrint('خطأ في تحميل إعدادات المظهر: $e');
      _themeMode = ThemeMode.system;
    }
    _isInitialized = true;
    notifyListeners();
  }

  /// تغيير وحفظ وضع المظهر
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      String modeStr;
      switch (mode) {
        case ThemeMode.light:
          modeStr = 'light';
          await prefs.setBool(_legacyDarkModeKey, false);
          break;
        case ThemeMode.dark:
          modeStr = 'dark';
          await prefs.setBool(_legacyDarkModeKey, true);
          break;
        case ThemeMode.system:
          modeStr = 'system';
          await prefs.remove(_legacyDarkModeKey);
          break;
      }
      await prefs.setString(_themeModeKey, modeStr);
    } catch (e) {
      debugPrint('خطأ في حفظ إعدادات المظهر: $e');
    }
  }

  Future<void> setLightMode() => setThemeMode(ThemeMode.light);
  Future<void> setDarkMode() => setThemeMode(ThemeMode.dark);
  Future<void> setSystemMode() => setThemeMode(ThemeMode.system);
}
