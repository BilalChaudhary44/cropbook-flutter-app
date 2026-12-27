import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Hashes secrets (passwords, app PIN) before they are written to disk.
///
/// A random per-secret salt is stored alongside the hash, so two users with
/// the same password get different stored values and simple look-up tables do
/// not work. This is a fully offline app, so a dedicated password-hashing
/// algorithm (bcrypt/scrypt/argon2) is not bundled; salted SHA-256 is used
/// instead. Never store the plain secret anywhere.
class SecureHash {
  SecureHash._();

  /// Returns a fresh random salt (16 bytes, URL-safe Base64).
  static String newSalt() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// Hex SHA-256 of `salt:value`.
  static String hash(String value, String salt) {
    return sha256.convert(utf8.encode('$salt:$value')).toString();
  }

  /// True when [value] hashes to [expectedHash] using [salt].
  static bool verify(String value, String expectedHash, String salt) {
    return hash(value, salt) == expectedHash;
  }
}
