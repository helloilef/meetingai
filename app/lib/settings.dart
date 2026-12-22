import 'package:shared_preferences/shared_preferences.dart';

/// Key/value storage that survives app restarts (Chapter 5, SharedPreferences).
class Settings {
  static const _kUrl = 'server_url';
  static const _kLang = 'language';

  // 10.0.2.2 = the address of YOUR computer seen from the Android emulator
  static const defaultUrl = 'http://127.0.0.1:8000';

  static Future<String> serverUrl() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kUrl) ?? defaultUrl; // default if the key does not exist
  }

  static Future<void> setServerUrl(String v) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kUrl, v);
  }

  static Future<String> language() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kLang) ?? 'en';
  }

  static Future<void> setLanguage(String v) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kLang, v);
  }
}
