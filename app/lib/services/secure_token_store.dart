import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/auth_tokens.dart';
import '../models/signed_in_account.dart';
import '../models/user_role.dart';

abstract interface class SecureStorageBackend {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureStorageBackend implements SecureStorageBackend {
  FlutterSecureStorageBackend({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Tokens live only here (Android Keystore-backed secure storage), never in
/// SharedPreferences (AUTH_API.md). Nothing is stored in prototype mode.
class SecureTokenStore {
  SecureTokenStore({SecureStorageBackend? backend})
    : _backend = backend ?? FlutterSecureStorageBackend();

  /// Legacy single-token key from Phase 1C.7; cleared with the session.
  static const accessTokenKey = 'auth_access_token';

  /// One JSON record per session, so tokens are written and removed
  /// together and a half-written pair can never be read back.
  static const sessionKey = 'auth_session';
  static const accountKey = 'auth_account';
  final SecureStorageBackend _backend;

  Future<String?> readAccessToken() => _backend.read(accessTokenKey);

  Future<void> saveAccessToken(String token) {
    if (token.isEmpty) throw ArgumentError.value(token, 'token', 'Empty token');
    return _backend.write(accessTokenKey, token);
  }

  Future<void> deleteAccessToken() => _backend.delete(accessTokenKey);

  Future<void> saveSession(AuthTokens tokens) =>
      _backend.write(sessionKey, jsonEncode(tokens.toStorage()));

  /// Safe profile fields used only to reopen the matching account while the
  /// backend is unreachable. They share Keystore-backed storage with the
  /// session and are never sufficient to authenticate by themselves.
  Future<void> saveAccount(SignedInAccount account) => _backend.write(
    accountKey,
    jsonEncode({
      'id': account.id,
      'role': account.role.name,
      'name': account.name,
      'identifier': account.identifier,
    }),
  );

  Future<SignedInAccount?> readAccount() async {
    final raw = await _backend.read(accountKey);
    if (raw == null) return null;
    try {
      final value = jsonDecode(raw);
      if (value is! Map<String, dynamic> ||
          value['id'] is! String ||
          value['name'] is! String ||
          value['identifier'] is! String) {
        throw const FormatException();
      }
      final role = UserRole.values.firstWhere(
        (item) => item.name == value['role'],
        orElse: () => throw const FormatException(),
      );
      return SignedInAccount(
        id: value['id'] as String,
        role: role,
        name: value['name'] as String,
        identifier: value['identifier'] as String,
      );
    } on FormatException {
      await _backend.delete(accountKey);
      return null;
    }
  }

  /// The stored session, or null. A damaged record is deleted rather than
  /// trusted.
  Future<AuthTokens?> readSession() async {
    final raw = await _backend.read(sessionKey);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) throw const FormatException();
      return AuthTokens.fromStorage(json);
    } on FormatException {
      await deleteSession();
      return null;
    }
  }

  Future<void> deleteSession() async {
    await _backend.delete(sessionKey);
    await _backend.delete(accessTokenKey);
    await _backend.delete(accountKey);
  }
}
