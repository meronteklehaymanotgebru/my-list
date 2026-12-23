import 'dart:async';

import 'package:todo_list/core/network/api_exception.dart';
import 'package:todo_list/features/auth/domain/auth_repository.dart';
import 'package:todo_list/features/auth/domain/user.dart';

const rigbe = User(id: 1, name: 'Rigbe', email: 'rigbe@example.com');

/// A stand-in for the API in tests. Set [error] to make every call fail, and
/// look at [calls] to see what was asked.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.user = rigbe});

  User user;
  ApiException? error;
  ApiException? meError;
  final calls = <String>[];

  /// If set, calls wait for it (to look at the "waiting" state).
  Completer<void>? gate;

  Session get _session => Session(token: 'token-1', user: user);

  Future<T> _run<T>(String call, T Function() result) async {
    calls.add(call);
    await gate?.future;
    if (error != null) throw error!;
    return result();
  }

  @override
  Future<Session> register({
    required String name,
    required String email,
    required String password,
  }) => _run('register $name $email', () {
    user = User(id: user.id, name: name, email: email);
    return _session;
  });

  @override
  Future<Session> login({required String email, required String password}) =>
      _run('login $email', () => _session);

  @override
  Future<void> logout(String token) => _run('logout $token', () {});

  @override
  Future<User> me() async {
    calls.add('me');
    if (meError != null) throw meError!;
    return user;
  }
}
