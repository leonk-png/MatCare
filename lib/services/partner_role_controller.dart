import 'package:flutter/foundation.dart';

import 'secure_local_preferences.dart';

/// Persists and broadcasts the active user role (`'mother'` or `'partner'`).
class PartnerRoleController extends ValueNotifier<String> {
  PartnerRoleController() : super('mother');

  static const _prefKey = 'matcare_user_role';

  bool get isPartner => value == 'partner';
  bool get isMother => value == 'mother';

  Future<void> load() async {
    try {
      final prefs = await SecureLocalPreferences.getInstance();
      final saved = await prefs.getString(_prefKey);
      if (saved == 'partner' || saved == 'mother') {
        value = saved!;
      }
    } catch (_) {}
  }

  Future<void> setRole(String role) async {
    final normalized = role == 'partner' ? 'partner' : 'mother';
    value = normalized;
    try {
      final prefs = await SecureLocalPreferences.getInstance();
      await prefs.setString(_prefKey, normalized);
    } catch (_) {}
  }
}

final PartnerRoleController matCareRoleController = PartnerRoleController();
