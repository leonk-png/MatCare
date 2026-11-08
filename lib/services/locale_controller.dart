import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages language state (English and Kiswahili) and persists preference.
class LocaleController extends ValueNotifier<Locale> {
  LocaleController() : super(const Locale('en'));

  static const _key = 'matcare_language_code';

  bool get isSwahili => value.languageCode == 'sw';

  Future<void> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final code = preferences.getString(_key);
      if (code == 'sw' || code == 'en') {
        value = Locale(code!);
      }
    } catch (_) {
      // Keep safe default on failure
      value = const Locale('en');
    }
  }

  Future<void> setLocale(Locale locale) async {
    final code = locale.languageCode == 'sw' ? 'sw' : 'en';
    value = Locale(code);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_key, code);
    } catch (_) {
      // Memory state still updated for the current session
    }
  }

  Future<void> setLanguageCode(String code) =>
      setLocale(Locale(code == 'sw' ? 'sw' : 'en'));

  Future<void> toggleLanguage() =>
      setLanguageCode(isSwahili ? 'en' : 'sw');
}

final matCareLocaleController = LocaleController();

