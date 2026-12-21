import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/todos/presentation/pages/todos_page.dart';

/// All the app's screens and their URLs, like React Router's route table.
/// There is only one screen for now, but this is where new ones are added.
///
/// It is a provider (not a global variable) so every test gets a fresh router.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const TodosPage()),
    ],
  );
});
