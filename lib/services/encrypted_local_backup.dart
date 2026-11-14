import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/helpers.dart';

/// Password-protected portable backup for private on-device MatCare data.
class EncryptedLocalBackup {
  EncryptedLocalBackup._();

  static const format = 'matcare-encrypted-backup';
  static const maxFileBytes = 20 * 1024 * 1024;
  static const _version = 1;
  static const _memoryKiB = 19456;
  static const _iterations = 2;
  static const _parallelism = 1;
  static const _aad = 'MatCare encrypted local backup v1';

  static final _cipher = AesGcm.with256bits();
  static final _kdf = Argon2id(
    parallelism: _parallelism,
    memory: _memoryKiB,
    iterations: _iterations,
    hashLength: 32,
  );

  static Future<Uint8List> encryptJson(
    String json, {
    required String password,
  }) async {
    _validatePassword(password);
    final salt = randomBytes(16);
    final key = await _kdf.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    final box = await _cipher.encrypt(
      utf8.encode(json),
      secretKey: key,
      aad: utf8.encode(_aad),
    );
    final envelope = <String, Object>{
      'format': format,
      'version': _version,
      'kdf': {
        'algorithm': 'argon2id',
        'memoryKiB': _memoryKiB,
        'iterations': _iterations,
        'parallelism': _parallelism,
        'salt': base64Encode(salt),
      },
      'cipher': {
        'algorithm': 'aes-256-gcm',
        'nonce': base64Encode(box.nonce),
        'ciphertext': base64Encode(box.cipherText),
        'mac': base64Encode(box.mac.bytes),
      },
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
  }

  static Future<Map<String, dynamic>> decryptJson(
    Uint8List bytes, {
    required String password,
  }) async {
    _validatePassword(password);
    if (bytes.isEmpty || bytes.length > maxFileBytes) {
      throw const FormatException('Backup file size is invalid.');
    }
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != format ||
        decoded['version'] != _version) {
      throw const FormatException('Unsupported MatCare backup file.');
    }
    final kdf = decoded['kdf'];
    final cipher = decoded['cipher'];
    if (kdf is! Map<String, dynamic> ||
        cipher is! Map<String, dynamic> ||
        kdf['algorithm'] != 'argon2id' ||
        kdf['memoryKiB'] != _memoryKiB ||
        kdf['iterations'] != _iterations ||
        kdf['parallelism'] != _parallelism ||
        cipher['algorithm'] != 'aes-256-gcm') {
      throw const FormatException('Unsupported MatCare backup settings.');
    }

    final salt = base64Decode(kdf['salt'] as String);
    final nonce = base64Decode(cipher['nonce'] as String);
    final ciphertext = base64Decode(cipher['ciphertext'] as String);
    final mac = Mac(base64Decode(cipher['mac'] as String));
    if (salt.length != 16 ||
        nonce.length != _cipher.nonceLength ||
        mac.bytes.length != _cipher.macAlgorithm.macLength) {
      throw const FormatException('Backup file is incomplete or damaged.');
    }

    final key = await _kdf.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    final plaintext = await _cipher.decrypt(
      SecretBox(ciphertext, nonce: nonce, mac: mac),
      secretKey: key,
      aad: utf8.encode(_aad),
    );
    final payload = jsonDecode(utf8.decode(plaintext));
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Backup data is not valid.');
    }
    return payload;
  }

  static void _validatePassword(String password) {
    if (password.trim().length < 12) {
      throw ArgumentError('Use a backup password with at least 12 characters.');
    }
  }
}
