import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Secure storage for MatCare-owned profile and health records.
///
/// Existing `matcare_*` preference values are moved to encrypted storage the
/// first time each record is read, or in bulk during export. The language
/// preference remains in SharedPreferences because it is not sensitive.
class SecureLocalPreferences {
  SecureLocalPreferences._();

  static final SecureLocalPreferences _instance = SecureLocalPreferences._();
  static const String _secureKeyPrefix = 'matcare_local_v1_';
  static const String languageKey = 'matcare_language_code';
  static const Set<String> _legacyKeys = {'companion_token'};

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      resetOnError: false,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
      synchronizable: false,
    ),
  );

  final Map<String, Future<void>> _tails = {};
  Future<void> _exclusiveTail = Future<void>.value();
  Completer<void>? _maintenanceGate;
  Completer<void>? _operationsDrained;
  int _activeOperations = 0;

  static Future<SecureLocalPreferences> getInstance() async => _instance;

  Future<T> _locked<T>(String key, Future<T> Function() operation) async {
    final previous = _tails[key] ?? Future<void>.value();
    final release = Completer<void>();
    _tails[key] = release.future;
    await previous;
    try {
      return await operation();
    } finally {
      release.complete();
      if (identical(_tails[key], release.future)) _tails.remove(key);
    }
  }

  Future<T> _withOperation<T>(
    String key,
    Future<T> Function() operation,
  ) async {
    while (_maintenanceGate != null) {
      await _maintenanceGate!.future;
    }
    _activeOperations++;
    try {
      return await _locked(key, operation);
    } finally {
      _activeOperations--;
      if (_activeOperations == 0) {
        _operationsDrained?.complete();
        _operationsDrained = null;
      }
    }
  }

  Future<T> _exclusive<T>(Future<T> Function() operation) async {
    final previousExclusive = _exclusiveTail;
    final releaseExclusive = Completer<void>();
    _exclusiveTail = releaseExclusive.future;
    await previousExclusive;

    final gate = Completer<void>();
    _maintenanceGate = gate;
    try {
      if (_activeOperations > 0) {
        final drained = Completer<void>();
        _operationsDrained = drained;
        await drained.future;
      }
      return await operation();
    } finally {
      _maintenanceGate = null;
      gate.complete();
      releaseExclusive.complete();
    }
  }

  String _secureKey(String key) => '$_secureKeyPrefix$key';

  Object? _decodeExportValue(Object? value) {
    if (value is! String) return value;
    final trimmed = value.trimLeft();
    if (!trimmed.startsWith('{') && !trimmed.startsWith('[')) return value;
    try {
      return jsonDecode(value);
    } on FormatException {
      return value;
    }
  }

  bool _isMatCareDataKey(String key) =>
      (key.startsWith('matcare_') && key != languageKey) ||
      _legacyKeys.contains(key);

  Future<Object?> _readUnlocked(String key) async {
    final stored = await _storage.read(key: _secureKey(key));
    if (stored != null) {
      // A previous process may have exited after the secure write but before
      // removing the plaintext preference. Finish that migration on next read.
      if (_isMatCareDataKey(key)) {
        final preferences = await SharedPreferences.getInstance();
        if (preferences.containsKey(key)) await preferences.remove(key);
      }
      return jsonDecode(stored);
    }

    final preferences = await SharedPreferences.getInstance();
    final legacy = preferences.get(key);
    if (legacy == null) return null;
    await _storage.write(key: _secureKey(key), value: jsonEncode(legacy));
    await preferences.remove(key);
    return legacy;
  }

  Future<void> _writeUnlocked(String key, Object value) async {
    await _storage.write(key: _secureKey(key), value: jsonEncode(value));
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(key);
  }

  Future<String?> getString(String key) async => _withOperation(key, () async {
    final value = await _readUnlocked(key);
    return value is String ? value : null;
  });

  Future<int?> getInt(String key) async => _withOperation(key, () async {
    final value = await _readUnlocked(key);
    return value is int ? value : null;
  });

  Future<bool?> getBool(String key) async => _withOperation(key, () async {
    final value = await _readUnlocked(key);
    return value is bool ? value : null;
  });

  Future<List<String>?> getStringList(String key) async =>
      _withOperation(key, () async {
        final value = await _readUnlocked(key);
        return value is List ? value.cast<String>() : null;
      });

  Future<void> setString(String key, String value) =>
      _withOperation(key, () => _writeUnlocked(key, value));

  Future<void> setInt(String key, int value) =>
      _withOperation(key, () => _writeUnlocked(key, value));

  Future<void> setBool(String key, bool value) =>
      _withOperation(key, () => _writeUnlocked(key, value));

  Future<void> setStringList(String key, List<String> value) =>
      _withOperation(key, () => _writeUnlocked(key, value));

  /// Reads, transforms, and stores one string value without allowing another
  /// update of the same key to interleave.
  Future<String?> updateString(
    String key,
    String? Function(String? currentValue) transform,
  ) => _withOperation(key, () async {
    final current = await _readUnlocked(key);
    final next = transform(current is String ? current : null);
    if (next == null) {
      await _storage.delete(key: _secureKey(key));
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(key);
    } else {
      await _writeUnlocked(key, next);
    }
    return next;
  });

  Future<void> remove(String key) => _withOperation(key, () async {
    await _storage.delete(key: _secureKey(key));
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(key);
  });

  /// Moves all legacy app records before creating the user's portable export.
  Future<Map<String, Object?>> exportData() => _exclusive(() async {
    final preferences = await SharedPreferences.getInstance();
    for (final key in preferences.getKeys().where(_isMatCareDataKey).toList()) {
      await _readUnlocked(key);
    }

    final data = <String, Object?>{};
    data['_exportMetadata'] = {
      'schemaVersion': 1,
      'exportedAtUtc': DateTime.now().toUtc().toIso8601String(),
    };
    final language = preferences.get(languageKey);
    if (language != null) data[languageKey] = language;

    final secureValues = await _storage.readAll();
    for (final entry in secureValues.entries) {
      if (!entry.key.startsWith(_secureKeyPrefix)) continue;
      final key = entry.key.substring(_secureKeyPrefix.length);
      try {
        data[key] = _decodeExportValue(jsonDecode(entry.value));
      } on FormatException {
        // Preserve malformed records as text so export never silently drops data.
        data[key] = entry.value;
      }
    }
    return data;
  });

  /// Exports the original preference value types for an encrypted restore file.
  Future<Map<String, Object?>> exportBackupData() => _exclusive(() async {
    final preferences = await SharedPreferences.getInstance();
    for (final key in preferences.getKeys().where(_isMatCareDataKey).toList()) {
      await _readUnlocked(key);
    }

    final data = <String, Object?>{
      '_exportMetadata': {
        'schemaVersion': 1,
        'exportedAtUtc': DateTime.now().toUtc().toIso8601String(),
      },
    };
    final language = preferences.get(languageKey);
    if (language is String) data[languageKey] = language;

    final secureValues = await _storage.readAll();
    for (final entry in secureValues.entries) {
      if (!entry.key.startsWith(_secureKeyPrefix)) continue;
      final key = entry.key.substring(_secureKeyPrefix.length);
      if (_legacyKeys.contains(key) || key.startsWith('__restore_stage_')) {
        continue;
      }
      try {
        data[key] = jsonDecode(entry.value);
      } on FormatException {
        data[key] = entry.value;
      }
    }
    return data;
  });

  /// Replaces only MatCare-owned local values from a validated backup.
  Future<void> restoreBackupData(
    Map<String, dynamic> data,
  ) => _exclusive(() async {
    final metadata = data['_exportMetadata'];
    if (metadata is! Map || metadata['schemaVersion'] != 1) {
      throw const FormatException('Unsupported MatCare backup version.');
    }

    final values = <String, Object?>{};
    for (final entry in data.entries) {
      final key = entry.key;
      if (key == '_exportMetadata') continue;
      if (key == languageKey) {
        if (entry.value is! String || !{'en', 'sw'}.contains(entry.value)) {
          throw const FormatException('Invalid language setting in backup.');
        }
        values[key] = entry.value;
        continue;
      }
      if (!_isMatCareDataKey(key) || _legacyKeys.contains(key)) {
        throw const FormatException('Backup contains an unknown data key.');
      }
      values[key] = entry.value;
    }

    final preferences = await SharedPreferences.getInstance();
    for (final key in preferences.getKeys().where(_isMatCareDataKey).toList()) {
      await _readUnlocked(key);
    }
    final priorLanguage = preferences.get(languageKey);
    final secureValues = await _storage.readAll();
    final priorSecureValues = <String, String>{
      for (final entry in secureValues.entries)
        if (entry.key.startsWith(_secureKeyPrefix) &&
            !entry.key.startsWith(_secureKey('__restore_stage_')))
          entry.key: entry.value,
    };
    final stagedKeys = <String>[];
    final encodedValues = <String, String>{
      for (final entry in values.entries)
        if (entry.key != languageKey) entry.key: jsonEncode(entry.value),
    };

    try {
      for (final entry in encodedValues.entries) {
        final stageKey = _secureKey('__restore_stage_${entry.key}');
        await _storage.write(key: stageKey, value: entry.value);
        stagedKeys.add(stageKey);
      }

      for (final key in priorSecureValues.keys) {
        await _storage.delete(key: key);
      }
      for (final entry in encodedValues.entries) {
        final stageKey = _secureKey('__restore_stage_${entry.key}');
        final stagedValue = await _storage.read(key: stageKey);
        if (stagedValue == null) {
          throw const FormatException('Could not stage backup data.');
        }
        await _storage.write(key: _secureKey(entry.key), value: stagedValue);
      }
      if (values[languageKey] case final String language) {
        await preferences.setString(languageKey, language);
      } else {
        await preferences.remove(languageKey);
      }
    } catch (_) {
      final currentValues = await _storage.readAll();
      for (final key in currentValues.keys.where(
        (key) =>
            key.startsWith(_secureKeyPrefix) &&
            !key.startsWith(_secureKey('__restore_stage_')),
      )) {
        await _storage.delete(key: key);
      }
      for (final entry in priorSecureValues.entries) {
        await _storage.write(key: entry.key, value: entry.value);
      }
      if (priorLanguage is String) {
        await preferences.setString(languageKey, priorLanguage);
      } else {
        await preferences.remove(languageKey);
      }
      rethrow;
    } finally {
      for (final stageKey in stagedKeys) {
        await _storage.delete(key: stageKey);
      }
    }
  });

  Future<void> deleteAll() => _exclusive(() async {
    final preferences = await SharedPreferences.getInstance();
    for (final key in preferences.getKeys().where(_isMatCareDataKey).toList()) {
      await _storage.delete(key: _secureKey(key));
      await preferences.remove(key);
    }
    final secureValues = await _storage.readAll();
    final secureKeys = secureValues.keys
        .where((key) => key.startsWith(_secureKeyPrefix))
        .toList();
    for (final key in secureKeys) {
      await _storage.delete(key: key);
    }
    await preferences.remove(languageKey);
  });
}
