import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';

/// Stores the user's display preference locally and notifies the app shell.
class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController() : super(ThemeMode.dark);

  static const _key = 'matcare_theme_mode';

  Future<void> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final mode = preferences.getBool(_key) == true
          ? ThemeMode.light
          : ThemeMode.dark;
      MatCareTheme.setLightMode(mode == ThemeMode.light);
      value = mode;
    } catch (_) {
      // Keep the safe default if local preferences cannot be read.
      MatCareTheme.setLightMode(false);
      value = ThemeMode.dark;
    }
  }

  Future<void> setLightMode(bool enabled) async {
    MatCareTheme.setLightMode(enabled);
    value = enabled ? ThemeMode.light : ThemeMode.dark;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_key, enabled);
  }
}

/// Shared controller so routes can change the app theme without recreating
/// navigation or losing in-progress forms.
final matCareThemeController = ThemeController();
