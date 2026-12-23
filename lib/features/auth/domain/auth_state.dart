import 'user.dart';

/// Whether this phone is logged in. Without an account the app works the same,
/// with the tasks only on this phone.
sealed class AuthState {
  const AuthState();
}

class SignedOut extends AuthState {
  /// [sessionExpired] is true when the server refused the token, so the app
  /// can say why the account was logged out.
  const SignedOut({this.sessionExpired = false});

  final bool sessionExpired;
}

class SignedIn extends AuthState {
  const SignedIn(this.session);

  final Session session;

  User get user => session.user;
}
