import 'package:flutter/material.dart';
import '../../../core/services/local_storage_service.dart';
import '../../../shared/theme/app_theme.dart';

class ThemeService extends ChangeNotifier {
  static final ThemeService _instance = ThemeService._internal();
  factory ThemeService() => _instance;
  ThemeService._internal();

  static ThemeService get instance => _instance;

  // Default theme settings
  ThemeMode _themeMode = ThemeMode.system;
  Color _accentColor = const Color(0xFF1B5886); // Blue Sapphire

  static const String _themeModeKey = 'theme_mode';
  static const String _accentColorKey = 'accent_color';

  // Getters
  ThemeMode get themeMode => _themeMode;
  Color get accentColor => _accentColor;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get isLightMode => _themeMode == ThemeMode.light;
  bool get isSystemMode => _themeMode == ThemeMode.system;

  // Theme mode methods
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _saveThemeMode();
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    switch (_themeMode) {
      case ThemeMode.light:
        await setThemeMode(ThemeMode.dark);
        break;
      case ThemeMode.dark:
        await setThemeMode(ThemeMode.light);
        break;
      case ThemeMode.system:
        await setThemeMode(ThemeMode.light);
        break;
    }
  }

  Future<void> setAccentColor(Color color) async {
    _accentColor = color;
    await _saveAccentColor();
    notifyListeners();
  }

  // Load saved theme settings
  Future<void> loadThemeSettings() async {
    try {
      final storage = LocalStorageService.instance;

      // Load theme mode
      final themeModeString = storage.getString(_themeModeKey);
      if (themeModeString != null) {
        _themeMode = _parseThemeMode(themeModeString);
      }

      // Load accent color
      final accentColorInt = storage.getInt(_accentColorKey);
      if (accentColorInt != null) {
        _accentColor = Color(accentColorInt);
      }
    } catch (e) {
      debugPrint('Error loading theme settings: $e');
    }
  }

  // Private helper methods
  Future<void> _saveThemeMode() async {
    try {
      await LocalStorageService.instance.setString(_themeModeKey, _themeMode.name);
    } catch (e) {
      debugPrint('Error saving theme mode: $e');
    }
  }

  Future<void> _saveAccentColor() async {
    try {
      await LocalStorageService.instance.setInt(_accentColorKey, _accentColor.value);
    } catch (e) {
      debugPrint('Error saving accent color: $e');
    }
  }

  ThemeMode _parseThemeMode(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.system;
    }
  }

  // Use the app theme definitions
  ThemeData get lightTheme => AppTheme.lightTheme;
  ThemeData get darkTheme => AppTheme.darkTheme;
}