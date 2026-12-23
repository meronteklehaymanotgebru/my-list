import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/app/app.dart';
import 'package:todo_list/app/theme.dart';
import 'package:todo_list/core/network/api_exception.dart';
import 'package:todo_list/features/auth/domain/user.dart';
import 'package:todo_list/features/auth/presentation/pages/login_page.dart';
import 'package:todo_list/features/auth/presentation/pages/register_page.dart';
import 'package:todo_list/features/auth/presentation/providers/auth_providers.dart';
import 'package:todo_list/features/todos/presentation/providers/todos_notifier.dart';

import '../../../support/fake_api_adapter.dart';
import '../../../support/fake_auth_repository.dart';
import '../../../support/in_memory_session_store.dart';
import '../../../support/in_memory_todo_repository.dart';

const _saved = Session(token: 'saved-token', user: rigbe);

/// The whole app, on the Settings tab, with a fake API.
Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  required InMemorySessionStore store,
  required FakeAuthRepository repo,
  String baseUrl = 'http://10.0.2.2:8000',
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        todoRepositoryProvider.overrideWithValue(InMemoryTodoRepository()),
        sessionStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(repo),
        apiBaseUrlProvider.overrideWithValue(baseUrl),
      ],
      child: const TodoApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(NavigationDestination, 'Settings'));
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(TodoApp)));
}

Future<void> _settle(WidgetTester tester) => tester.pumpAndSettle();

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  late InMemorySessionStore store;
  late FakeAuthRepository repo;

  setUp(() {
    store = InMemorySessionStore();
    repo = FakeAuthRepository();
  });

  group('the Account card in Settings', () {
    testWidgets('without an account it says tasks stay on this phone', (
      tester,
    ) async {
      await _pumpApp(tester, store: store, repo: repo);

      expect(find.text('Not logged in'), findsOneWidget);
      expect(
        find.text('Your tasks are saved on this phone only.'),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
    });

    testWidgets('a build without an API address says accounts are off', (
      tester,
    ) async {
      await _pumpApp(tester, store: store, repo: repo, baseUrl: '');

      expect(find.text('Accounts are off in this build'), findsOneWidget);
      expect(find.text('Log in'), findsNothing);
    });

    testWidgets('a saved login shows the name and email, and Log out', (
      tester,
    ) async {
      store.session = _saved;
      await _pumpApp(tester, store: store, repo: repo);

      expect(find.text('Rigbe'), findsOneWidget);
      expect(find.text('rigbe@example.com'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
      expect(find.text('Not logged in'), findsNothing);
    });

    testWidgets('the other Settings rows are still there', (tester) async {
      await _pumpApp(tester, store: store, repo: repo);

      expect(find.text('Dark mode'), findsOneWidget);
      expect(find.text('No tasks yet'), findsOneWidget);
    });

    testWidgets('Log out forgets the login and shows the logged-out card', (
      tester,
    ) async {
      store.session = _saved;
      await _pumpApp(tester, store: store, repo: repo);

      await tester.tap(find.text('Log out'));
      await _settle(tester);

      expect(find.text('Not logged in'), findsOneWidget);
      expect(store.session, isNull);
      expect(repo.calls, contains('logout saved-token'));
    });

    testWidgets('the logged-in card is read out as one sentence', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      store.session = _saved;
      await _pumpApp(tester, store: store, repo: repo);

      expect(
        find.bySemanticsLabel('Logged in as Rigbe, rigbe@example.com'),
        findsOneWidget,
      );
      semantics.dispose();
    });
  });

  group('logging in', () {
    Future<void> openLogin(WidgetTester tester) async {
      await _pumpApp(tester, store: store, repo: repo);
      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await _settle(tester);
    }

    testWidgets('the page has an email, a password and a way back', (
      tester,
    ) async {
      await openLogin(tester);

      expect(find.text('Log in'), findsWidgets);
      expect(_field('Email'), findsOneWidget);
      expect(_field('Password'), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
    });

    testWidgets('empty fields are caught before asking the server', (
      tester,
    ) async {
      await openLogin(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await _settle(tester);

      expect(find.text('Enter your email'), findsOneWidget);
      expect(find.text('Enter your password'), findsOneWidget);
      expect(repo.calls, isEmpty);
    });

    testWidgets('an email without @ is caught', (tester) async {
      await openLogin(tester);
      await tester.enterText(_field('Email'), 'rigbe');
      await tester.enterText(_field('Password'), 'a-long-password');

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await _settle(tester);

      expect(find.text('Enter a valid email'), findsOneWidget);
      expect(repo.calls, isEmpty);
    });

    testWidgets('a good login signs in and returns to Settings', (
      tester,
    ) async {
      await openLogin(tester);
      await tester.enterText(_field('Email'), ' rigbe@example.com ');
      await tester.enterText(_field('Password'), 'a-long-password');

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await _settle(tester);

      expect(repo.calls, ['login rigbe@example.com']);
      expect(store.session!.token, 'token-1');
      expect(find.text('Log out'), findsOneWidget);
      expect(find.text('Not logged in'), findsNothing);
    });

    testWidgets('a wrong password shows the server message on the email', (
      tester,
    ) async {
      repo.error = const ApiException(
        code: 'validation_failed',
        message: 'x',
        statusCode: 422,
        errors: {
          'email': ['The provided credentials are incorrect.'],
        },
      );
      await openLogin(tester);
      await tester.enterText(_field('Email'), 'rigbe@example.com');
      await tester.enterText(_field('Password'), 'wrong-password');

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await _settle(tester);

      expect(
        find.text('The provided credentials are incorrect.'),
        findsOneWidget,
      );
      expect(find.text('Not logged in'), findsNothing); // still on the page
      expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
      expect(store.session, isNull);
    });

    testWidgets('no connection says so, and the form keeps what was typed', (
      tester,
    ) async {
      repo.error = const ApiException(code: 'network', message: 'offline');
      await openLogin(tester);
      await tester.enterText(_field('Email'), 'rigbe@example.com');
      await tester.enterText(_field('Password'), 'a-long-password');

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await _settle(tester);

      expect(find.textContaining("Can't reach the server"), findsOneWidget);
      expect(find.text('rigbe@example.com'), findsOneWidget);
    });

    testWidgets('too many tries says how long to wait', (tester) async {
      repo.error = const ApiException(
        code: 'too_many_requests',
        message: 'x',
        statusCode: 429,
        retryAfter: Duration(seconds: 45),
      );
      await openLogin(tester);
      await tester.enterText(_field('Email'), 'rigbe@example.com');
      await tester.enterText(_field('Password'), 'a-long-password');

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await _settle(tester);

      expect(find.textContaining('45 seconds'), findsOneWidget);
    });

    testWidgets('while waiting the button is off, so it cannot send twice', (
      tester,
    ) async {
      repo.gate = Completer<void>();
      await openLogin(tester);
      await tester.enterText(_field('Email'), 'rigbe@example.com');
      await tester.enterText(_field('Password'), 'a-long-password');

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await tester.pump();

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      repo.gate!.complete();
      await _settle(tester);
      expect(repo.calls, hasLength(1));
    });

    testWidgets('the password can be shown and hidden', (tester) async {
      await openLogin(tester);
      EditableText field() => tester.widget<EditableText>(
        find.descendant(
          of: _field('Password'),
          matching: find.byType(EditableText),
        ),
      );
      expect(field().obscureText, isTrue);

      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();

      expect(field().obscureText, isFalse);
      expect(find.byTooltip('Hide password'), findsOneWidget);
    });

    testWidgets('the back arrow leaves without an account', (tester) async {
      await openLogin(tester);

      await tester.tap(find.byType(BackButton));
      await _settle(tester);

      expect(find.text('Not logged in'), findsOneWidget);
    });

    testWidgets('Create an account switches pages, and back returns to '
        'Settings in one step', (tester) async {
      await openLogin(tester);

      await tester.tap(find.text('Create an account'));
      await _settle(tester);
      expect(_field('Name'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await _settle(tester);
      expect(find.text('Not logged in'), findsOneWidget);
    });
  });

  group('creating an account', () {
    Future<void> openRegister(WidgetTester tester) async {
      await _pumpApp(tester, store: store, repo: repo);
      await tester.tap(find.text('Create account'));
      await _settle(tester);
    }

    testWidgets('a short password is caught', (tester) async {
      await openRegister(tester);
      await tester.enterText(_field('Name'), 'Rigbe');
      await tester.enterText(_field('Email'), 'rigbe@example.com');
      await tester.enterText(_field('Password'), 'short');

      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await _settle(tester);

      expect(find.text('Use at least 8 characters'), findsOneWidget);
      expect(repo.calls, isEmpty);
    });

    testWidgets('a good form creates the account and signs in', (tester) async {
      await openRegister(tester);
      await tester.enterText(_field('Name'), 'Meron');
      await tester.enterText(_field('Email'), 'meron@example.com');
      await tester.enterText(_field('Password'), 'a-long-password');

      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await _settle(tester);

      expect(repo.calls, ['register Meron meron@example.com']);
      expect(find.text('Meron'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
    });

    testWidgets('an email that is taken shows the server message', (
      tester,
    ) async {
      repo.error = const ApiException(
        code: 'validation_failed',
        message: 'x',
        statusCode: 422,
        errors: {
          'email': ['The email has already been taken.'],
        },
      );
      await openRegister(tester);
      await tester.enterText(_field('Name'), 'Meron');
      await tester.enterText(_field('Email'), 'meron@example.com');
      await tester.enterText(_field('Password'), 'a-long-password');

      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await _settle(tester);

      expect(find.text('The email has already been taken.'), findsOneWidget);
    });

    testWidgets('the name is limited to 100 characters', (tester) async {
      await openRegister(tester);
      await tester.enterText(_field('Name'), 'a' * 150);

      final field = tester.widget<EditableText>(
        find.descendant(
          of: _field('Name'),
          matching: find.byType(EditableText),
        ),
      );
      expect(field.controller.text, hasLength(100));
    });

    testWidgets('I already have an account opens the login page', (
      tester,
    ) async {
      await openRegister(tester);

      await tester.tap(find.text('I already have an account'));
      await _settle(tester);

      expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
    });
  });

  group('when the server refuses the token', () {
    testWidgets('the account is logged out and the login page opens with '
        'a note', (tester) async {
      store.session = _saved;
      final container = await _pumpApp(tester, store: store, repo: repo);
      expect(find.text('Log out'), findsOneWidget);

      await container.read(authProvider.notifier).sessionExpired();
      await _settle(tester);

      expect(
        find.text('Your session ended. Please log in again.'),
        findsOneWidget,
      );
      expect(_field('Email'), findsOneWidget);
      expect(store.session, isNull);
    });

    testWidgets('after logging in again the app is back on the page it was '
        'on', (tester) async {
      store.session = _saved;
      final container = await _pumpApp(tester, store: store, repo: repo);
      await container.read(authProvider.notifier).sessionExpired();
      await _settle(tester);

      await tester.enterText(_field('Email'), 'rigbe@example.com');
      await tester.enterText(_field('Password'), 'a-long-password');
      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await _settle(tester);

      expect(find.text('Log out'), findsOneWidget);
    });

    testWidgets('a plain Log out does not open the login page', (tester) async {
      store.session = _saved;
      await _pumpApp(tester, store: store, repo: repo);

      await tester.tap(find.text('Log out'));
      await _settle(tester);

      expect(_field('Email'), findsNothing);
    });

    testWidgets('a real 401 from the API, through the real client, does '
        'the same', (tester) async {
      store.session = _saved;
      final adapter = FakeApiAdapter([
        FakeReply(401, {
          'message': 'Unauthenticated.',
          'code': 'unauthenticated',
        }),
      ]);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todoRepositoryProvider.overrideWithValue(InMemoryTodoRepository()),
            sessionStoreProvider.overrideWithValue(store),
            apiBaseUrlProvider.overrideWithValue('http://10.0.2.2:8000'),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              ref.read(apiClientProvider).httpClientAdapter = adapter;
              return const TodoApp();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The check that runs at start (GET /me) got the 401.
      expect(adapter.requests.single.uri.path, '/api/v1/me');
      expect(
        adapter.requests.single.headers['authorization'],
        'Bearer saved-token',
      );
      expect(
        find.text('Your session ended. Please log in again.'),
        findsOneWidget,
      );
      expect(store.session, isNull);
    });
  });

  for (final (name, page) in [
    ('login', const LoginPage(sessionExpired: true)),
    ('register', const RegisterPage()),
  ]) {
    testWidgets('the $name page fits a small screen with 2x text, the '
        'keyboard open and the dark theme', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionStoreProvider.overrideWithValue(store),
            authRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(theme: AppTheme.dark, home: page),
        ),
      );

      // The page scrolls, so the button can always be reached.
      await tester.scrollUntilVisible(
        find.byType(FilledButton),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(FilledButton), findsOneWidget);
    });
  }
}
