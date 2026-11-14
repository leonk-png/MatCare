import 'dart:convert';

import 'package:flutter/services.dart';

import 'secure_local_preferences.dart';

import '../data/weekly_milestones.dart';

/// Encodes a snapshot of the pregnancy state into a base-64 URI that can be
/// shared via the platform share sheet.
///
/// The token format is a base-64-encoded JSON string so it works without a
/// backend: `matcare://companion?token=<base64>`
///
/// For a future backend integration the token can be exchanged for a
/// server-side session, but for the MVP everything is local.
class CompanionShareService {
  static const _prefKey = 'matcare_companion_token';
  static const _legacyPrefKey = 'companion_token';

  /// Builds and stores a shareable token from current local state.
  ///
  /// [week] – current pregnancy week.
  /// [dueDate] – ISO 8601 due-date string (may be null).
  /// [bagItems] – full list of hospital bag items.
  /// [packedItems] – set of item titles already packed.
  /// [appointments] – list of appointment maps: {title, date, location}.
  /// [companionName] – optional name of the companion being invited.
  static Future<String> generateToken({
    required int week,
    String? dueDate,
    required List<String> bagItems,
    required Set<String> packedItems,
    required List<Map<String, String>> appointments,
    String companionName = '',
  }) async {
    final milestone = milestoneForWeek(week);
    final payload = {
      'week': week,
      'dueDate': dueDate ?? '',
      'companionName': companionName,
      'babyEmoji': milestone.emoji,
      'babySizeComparison': milestone.sizeComparison,
      'babyLength': milestone.lengthCm,
      'babyWeight': milestone.weightG,
      'babyHighlights': milestone.highlights,
      'bagItems': bagItems,
      'packedItems': packedItems.toList(),
      'appointments': appointments,
      'generatedAt': DateTime.now().toIso8601String(),
    };
    final token = base64Url.encode(utf8.encode(jsonEncode(payload)));
    final prefs = await SecureLocalPreferences.getInstance();
    await prefs.setString(_prefKey, token);
    return token;
  }

  /// Rebuilds a [CompanionSnapshot] from a previously generated token.
  static CompanionSnapshot? decode(String token) {
    try {
      final json = jsonDecode(
        utf8.decode(base64Url.decode(token)),
      ) as Map<String, dynamic>;
      return CompanionSnapshot.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  /// Loads the last stored token from preferences.
  static Future<String?> storedToken() async {
    final prefs = await SecureLocalPreferences.getInstance();
    final token = await prefs.getString(_prefKey);
    if (token != null) {
      await prefs.remove(_legacyPrefKey);
      return token;
    }
    final legacyToken = await prefs.getString(_legacyPrefKey);
    if (legacyToken != null) {
      await prefs.setString(_prefKey, legacyToken);
      await prefs.remove(_legacyPrefKey);
    }
    return legacyToken;
  }

  /// Builds the shareable URL.
  static String shareUrl(String token) => 'matcare://companion?token=$token';

  /// Copies the share URL to the clipboard and returns it.
  static Future<String> copyToClipboard(String token) async {
    final url = shareUrl(token);
    await Clipboard.setData(ClipboardData(text: url));
    return url;
  }
}

/// Decoded snapshot of a companion share payload.
class CompanionSnapshot {
  const CompanionSnapshot({
    required this.week,
    required this.dueDate,
    required this.companionName,
    required this.babyEmoji,
    required this.babySizeComparison,
    required this.babyLength,
    required this.babyWeight,
    required this.babyHighlights,
    required this.bagItems,
    required this.packedItems,
    required this.appointments,
    required this.generatedAt,
  });

  final int week;
  final String dueDate;
  final String companionName;
  final String babyEmoji;
  final String babySizeComparison;
  final String babyLength;
  final String babyWeight;
  final List<String> babyHighlights;
  final List<String> bagItems;
  final Set<String> packedItems;
  final List<Map<String, String>> appointments;
  final DateTime generatedAt;

  factory CompanionSnapshot.fromJson(Map<String, dynamic> j) =>
      CompanionSnapshot(
        week: (j['week'] as num).toInt(),
        dueDate: j['dueDate'] as String? ?? '',
        companionName: j['companionName'] as String? ?? '',
        babyEmoji: j['babyEmoji'] as String? ?? '👶',
        babySizeComparison: j['babySizeComparison'] as String? ?? '',
        babyLength: j['babyLength'] as String? ?? '',
        babyWeight: j['babyWeight'] as String? ?? '',
        babyHighlights: (j['babyHighlights'] as List<dynamic>? ?? [])
            .cast<String>(),
        bagItems: (j['bagItems'] as List<dynamic>? ?? []).cast<String>(),
        packedItems: (j['packedItems'] as List<dynamic>? ?? [])
            .cast<String>()
            .toSet(),
        appointments: (j['appointments'] as List<dynamic>? ?? [])
            .map((e) => Map<String, String>.from(e as Map))
            .toList(),
        generatedAt:
            DateTime.tryParse(j['generatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
