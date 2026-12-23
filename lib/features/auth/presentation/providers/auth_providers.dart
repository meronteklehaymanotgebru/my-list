import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../data/api_auth_repository.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_state.dart';
import '../../domain/session_store.dart';
import '../../domain/user.dart';

/// Has no value on purpose: `main.dart` and tests override it.
final sessionStoreProvider = Provider<SessionStore>(
  (ref) => throw UnimplementedError(
    'sessionStoreProvider must be overridden in ProviderScope.',
  ),
);

/// The API address from `--dart-define=API_BASE_URL=...`. Empty: no accounts.
final apiBaseUrlProvider = Provider<String>((ref) => apiBaseUrl);

/// The HTTP client for the API. It sends the login token on every request, and
/// logs the account out when the server refuses that token.
final apiClientProvider = Provider<Dio>(
  (ref) => createApiClient(
    baseUrl: ref.watch(apiBaseUrlProvider),
    token: () => switch (ref.read(authProvider).value) {
      SignedIn(:final session) => session.token,
      _ => null,
    },
    onUnauthorized: () => ref.read(authProvider.notifier).sessionExpired(),
  ),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => ApiAuthRepository(ref.watch(apiClientProvider)),
);

/// Who is logged in, if anyone. The failing methods throw `ApiException`, for
/// the page to show.
class AuthNotifier extends AsyncNotifier<AuthState> {
  SessionStore get _store => ref.read(sessionStoreProvider);
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<AuthState> build() async {
    final session = await _store.read();
    if (session == null) return const SignedOut();
    // Shown at once, even without a connection. The server is asked in the
    // background whether the token still works (a 401 logs out) and for the
    // latest name. It starts after this method has returned, so the state is
    // set by then.
    Future(_refreshUser);
    return SignedIn(session);
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async => _signIn(
    await _repo.register(name: name, email: email, password: password),
  );

  Future<void> login({required String email, required String password}) async =>
      _signIn(await _repo.login(email: email, password: password));

  /// Logs out on this phone straight away, then tells the server to revoke the
  /// token. If the phone is offline the token stays valid on the server, but
  /// it is gone from this phone.
  Future<void> logout() async {
    final current = state.value;
    if (current is! SignedIn) return;
    await _store.clear();
    state = const AsyncData(SignedOut());
    try {
      await _repo.logout(current.session.token);
    } on Exception {
      // Nothing more to do on this phone.
    }
  }

  /// The server refused the token: forget the login and say why.
  Future<void> sessionExpired() async {
    if (state.value is! SignedIn) return;
    await _store.clear();
    state = const AsyncData(SignedOut(sessionExpired: true));
  }

  Future<void> _signIn(Session session) async {
    await _store.write(session);
    state = AsyncData(SignedIn(session));
  }

  Future<void> _refreshUser() async {
    try {
      final user = await _repo.me();
      final current = state.value;
      if (current is SignedIn && current.user != user) {
        final session = current.session.withUser(user);
        await _store.write(session);
        state = AsyncData(SignedIn(session));
      }
    } on Exception {
      // Offline or a server problem: keep what is saved.
    }
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
