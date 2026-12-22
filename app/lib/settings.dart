import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light / dark / system theme, changed from the Settings screen.
final ValueNotifier<ThemeMode> themeMode =
    ValueNotifier<ThemeMode>(ThemeMode.system);

/// Key/value storage that survives app restarts (Chapter 5, SharedPreferences).
class Settings {
  static const _kUrl = 'server_url';
  static const _kLang = 'language';
  static const _kTheme = 'theme_mode';
  static const _kDraftTitle = 'draft_title';
  static const _kDraftText = 'draft_text';

  // 127.0.0.1 works with "adb reverse tcp:8000 tcp:8000" (USB phone).
  // Emulator: http://10.0.2.2:8000 (10.0.2.2 = your PC seen from the emulator).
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

  static Future<ThemeMode> themeMode() async {
    final p = await SharedPreferences.getInstance();
    switch (p.getString(_kTheme)) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static Future<void> setThemeMode(ThemeMode m) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kTheme, m.name); // 'system' | 'light' | 'dark'
  }

  // ---- unfinished "New meeting" draft (the onSaveInstanceState idea) ----
  static Future<void> saveDraft(String title, String text) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kDraftTitle, title);
    await p.setString(_kDraftText, text);
  }

  static Future<List<String>> loadDraft() async {
    final p = await SharedPreferences.getInstance();
    return [p.getString(_kDraftTitle) ?? '', p.getString(_kDraftText) ?? ''];
  }

  static Future<void> clearDraft() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kDraftTitle);
    await p.remove(_kDraftText);
  }
}
