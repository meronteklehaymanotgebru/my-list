import 'user.dart';

/// Talking to the accounts part of the API. Every method throws an
/// `ApiException` when the call fails.
abstract interface class AuthRepository {
  Future<Session> register({
    required String name,
    required String email,
    required String password,
  });

  Future<Session> login({required String email, required String password});

  /// Revokes [token] on the server. Only that token: other devices stay in.
  Future<void> logout(String token);

  /// The user the current token belongs to.
  Future<User> me();
}
