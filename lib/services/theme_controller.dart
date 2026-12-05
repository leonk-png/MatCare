import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages app appearance ([ThemeMode.light], [ThemeMode.dark], [ThemeMode.system])
/// and persists the user's preference locally.
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController() : super(ThemeMode.light);

  static const _key = 'matcare_theme_mode';

  Future<void> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final raw = preferences.getString(_key);
      value = _decode(raw);
    } catch (_) {
      value = ThemeMode.light;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    value = mode;
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_key, _encode(mode));
    } catch (_) {
      // Keep in-memory state for the active session
    }
  }

  static ThemeMode _decode(String? raw) => switch (raw) {
    'dark' => ThemeMode.dark,
    'system' => ThemeMode.system,
    _ => ThemeMode.light,
  };

  static String _encode(ThemeMode mode) => switch (mode) {
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
    ThemeMode.light => 'light',
  };
}

final matCareThemeController = ThemeController();
