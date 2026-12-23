import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/spacing.dart';
import '../../domain/auth_state.dart';
import '../../domain/user.dart';
import '../providers/auth_providers.dart';

/// The Account card in Settings. Without an account the app works the same;
/// the tasks just stay on this phone. The router says where "Log in" and
/// "Create account" lead, so this feature does not import the router.
class AccountSection extends ConsumerWidget {
  const AccountSection({
    super.key,
    required this.onLogIn,
    required this.onCreateAccount,
    this.whenLoggedIn,
  });

  final VoidCallback onLogIn;
  final VoidCallback onCreateAccount;

  /// Shown under the account when someone is logged in. The router puts the
  /// sync status here, so this feature does not import the sync one.
  final Widget? whenLoggedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(apiBaseUrlProvider).isEmpty) {
      return const _Message(
        icon: Icons.cloud_off_outlined,
        title: 'Accounts are off in this build',
        detail: 'Your tasks are saved on this phone.',
      );
    }
    final auth = ref.watch(authProvider).value;
    if (auth is SignedIn) {
      return _SignedIn(user: auth.user, extra: whenLoggedIn);
    }
    return _SignedOut(onLogIn: onLogIn, onCreateAccount: onCreateAccount);
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                Text(detail, style: text.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SignedOut extends StatelessWidget {
  const _SignedOut({required this.onLogIn, required this.onCreateAccount});

  final VoidCallback onLogIn;
  final VoidCallback onCreateAccount;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Message(
          icon: Icons.person_outline,
          title: 'Not logged in',
          detail: 'Your tasks are saved on this phone only.',
        ),
        Wrap(
          spacing: Spacing.sm,
          children: [
            FilledButton(onPressed: onLogIn, child: const Text('Log in')),
            TextButton(
              onPressed: onCreateAccount,
              child: const Text('Create account'),
            ),
          ],
        ),
        const SizedBox(height: Spacing.sm),
      ],
    );
  }
}

class _SignedIn extends ConsumerWidget {
  const _SignedIn({required this.user, this.extra});

  final User user;
  final Widget? extra;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: 'Logged in as ${user.name}, ${user.email}',
          excludeSemantics: true,
          child: _Message(
            icon: Icons.account_circle_outlined,
            title: user.name,
            detail: user.email,
          ),
        ),
        ?extra,
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: () => ref.read(authProvider.notifier).logout(),
            child: const Text('Log out'),
          ),
        ),
        const SizedBox(height: Spacing.sm),
      ],
    );
  }
}
