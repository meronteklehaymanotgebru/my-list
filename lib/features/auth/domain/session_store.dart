import 'user.dart';

/// Where the login is kept between runs.
abstract interface class SessionStore {
  /// The saved login, or null if there is none.
  Future<Session?> read();

  Future<void> write(Session session);

  Future<void> clear();
}
