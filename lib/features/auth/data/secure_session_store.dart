import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/session_store.dart';
import '../domain/user.dart';

/// Keeps the login in the phone's secure storage (encrypted with a key in the
/// Android Keystore). The token is never written to the database or to plain
/// preferences.
class SecureSessionStore implements SessionStore {
  SecureSessionStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';

  @override
  Future<Session?> read() async {
    final token = await _storage.read(key: _tokenKey);
    final user = await _storage.read(key: _userKey);
    if (token == null || user == null) return null;
    try {
      return Session(
        token: token,
        user: User.fromJson(jsonDecode(user) as Map<String, dynamic>),
      );
    } on Object {
      // A damaged copy is the same as no login: the user logs in again.
      return null;
    }
  }

  @override
  Future<void> write(Session session) async {
    await _storage.write(key: _tokenKey, value: session.token);
    await _storage.write(
      key: _userKey,
      value: jsonEncode(session.user.toJson()),
    );
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }
}
