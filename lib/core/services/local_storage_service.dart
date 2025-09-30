import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class LocalStorageService {
  static LocalStorageService? _instance;
  SharedPreferences? _preferences;

  LocalStorageService._();

  static LocalStorageService get instance {
    _instance ??= LocalStorageService._();
    return _instance!;
  }

  Future<void> init() async {
    _preferences ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get preferences {
    if (_preferences == null) {
      throw Exception('LocalStorageService not initialized. Call init() first.');
    }
    return _preferences!;
  }

  // String operations
  Future<bool> setString(String key, String value) async {
    await init();
    return preferences.setString(key, value);
  }

  String? getString(String key) {
    return preferences.getString(key);
  }

  // Bool operations
  Future<bool> setBool(String key, bool value) async {
    await init();
    return preferences.setBool(key, value);
  }

  bool? getBool(String key) {
    return preferences.getBool(key);
  }

  // Int operations
  Future<bool> setInt(String key, int value) async {
    await init();
    return preferences.setInt(key, value);
  }

  int? getInt(String key) {
    return preferences.getInt(key);
  }

  // Double operations
  Future<bool> setDouble(String key, double value) async {
    await init();
    return preferences.setDouble(key, value);
  }

  double? getDouble(String key) {
    return preferences.getDouble(key);
  }

  // List operations
  Future<bool> setStringList(String key, List<String> value) async {
    await init();
    return preferences.setStringList(key, value);
  }

  List<String>? getStringList(String key) {
    return preferences.getStringList(key);
  }

  // Remove operations
  Future<bool> remove(String key) async {
    await init();
    return preferences.remove(key);
  }

  // Clear all
  Future<bool> clear() async {
    await init();
    return preferences.clear();
  }

  // Check if key exists
  bool containsKey(String key) {
    return preferences.containsKey(key);
  }

  // Get all keys
  Set<String> getKeys() {
    return preferences.getKeys();
  }

  // Teacher session management
  Future<bool> setCurrentTeacherId(String teacherId) async {
    return await setString('current_teacher_id', teacherId);
  }

  String? getCurrentTeacherId() {
    return getString('current_teacher_id');
  }

  Future<bool> setRememberLogin(bool remember) async {
    return await setBool('remember_login', remember);
  }

  bool getRememberLogin() {
    return getBool('remember_login') ?? false;
  }

  Future<bool> setRememberedUsername(String username) async {
    return await setString('remembered_username', username);
  }

  String? getRememberedUsername() {
    return getString('remembered_username');
  }

  // App settings
  Future<bool> setThemeMode(String mode) async {
    return await setString('theme_mode', mode);
  }

  String getThemeMode() {
    return getString('theme_mode') ?? 'system';
  }

  Future<bool> setLanguage(String language) async {
    return await setString('language', language);
  }

  String getLanguage() {
    return getString('language') ?? 'en';
  }

  // First time launch
  Future<bool> setFirstTimeLaunch(bool isFirstTime) async {
    return await setBool('is_first_time_launch', isFirstTime);
  }

  bool isFirstTimeLaunch() {
    return getBool('is_first_time_launch') ?? true;
  }

  Future<bool> setFirstLaunchCompleted() async {
    return await setBool('is_first_time_launch', false);
  }

  // Logout
  Future<void> logout() async {
    await remove('current_teacher_id');
    debugPrint('User logged out - session cleared');
  }

  // Clear all user data (for reset functionality)
  Future<void> clearAllUserData() async {
    await remove('current_teacher_id');
    await remove('remembered_username');
    await remove('remember_login');
    await setFirstTimeLaunch(true);
    debugPrint('All user data cleared');
  }
}