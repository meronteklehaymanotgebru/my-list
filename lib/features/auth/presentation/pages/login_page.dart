import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/spacing.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_form_parts.dart';
import '../widgets/auth_form_state.dart';

/// Log in. [sessionExpired] adds a note saying why the page opened by itself.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.sessionExpired = false});

  final bool sessionExpired;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> with AuthFormState {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _logIn() => submit(
    () => ref
        .read(authProvider.notifier)
        .login(email: _email.text.trim(), password: _password.text),
  );

  @override
  Widget build(BuildContext context) {
    final message = banner;
    return AuthPageFrame(
      title: 'Log in',
      children: [
        if (widget.sessionExpired && message == null) ...[
          const FormBanner(
            message: 'Your session ended. Please log in again.',
            isError: false,
          ),
          const SizedBox(height: Spacing.md),
        ],
        if (message != null) ...[
          FormBanner(message: message),
          const SizedBox(height: Spacing.md),
        ],
        Form(
          key: formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: AuthValidators.email,
                decoration: InputDecoration(
                  labelText: 'Email',
                  errorText: serverError('email'),
                  errorMaxLines: 3,
                ),
              ),
              const SizedBox(height: Spacing.md),
              PasswordField(
                controller: _password,
                validator: (v) => AuthValidators.required(v, 'your password'),
                errorText: serverError('password'),
                onSubmitted: _logIn,
              ),
            ],
          ),
        ),
        const SizedBox(height: Spacing.lg),
        SubmitButton(
          label: 'Log in',
          submitting: submitting,
          onPressed: _logIn,
        ),
        const SizedBox(height: Spacing.sm),
        TextButton(
          onPressed: submitting
              ? null
              : () => context.pushReplacement(AuthRoute.register),
          child: const Text('Create an account'),
        ),
      ],
    );
  }
}
