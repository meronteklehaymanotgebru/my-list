import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_routes.dart';
import '../features/auth/domain/auth_state.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import 'router.dart';

/// When the server refuses the login token, the account is logged out and the
/// login page opens by itself. It also makes the app read the saved login at
/// start, so the token check runs even before Settings is opened.
class SessionExpiredListener extends ConsumerWidget {
  const SessionExpiredListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authProvider, (previous, next) {
      final wasSignedIn = previous?.value is SignedIn;
      final state = next.value;
      if (wasSignedIn && state is SignedOut && state.sessionExpired) {
        ref
            .read(routerProvider)
            .push<void>(AuthRoute.login(sessionExpired: true));
      }
    });
    return child;
  }
}
