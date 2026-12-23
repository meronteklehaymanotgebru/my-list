import 'package:todo_list/features/auth/domain/session_store.dart';
import 'package:todo_list/features/auth/domain/user.dart';

/// A stand-in for the secure storage in tests.
class InMemorySessionStore implements SessionStore {
  InMemorySessionStore([this.session]);

  Session? session;
  bool failWrites = false;

  @override
  Future<Session?> read() async => session;

  @override
  Future<void> write(Session value) async {
    if (failWrites) throw StateError('cannot write');
    session = value;
  }

  @override
  Future<void> clear() async => session = null;
}
