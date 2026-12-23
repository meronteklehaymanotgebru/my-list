import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/spacing.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_form_parts.dart';
import '../widgets/auth_form_state.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage>
    with AuthFormState {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _register() => submit(
    () => ref
        .read(authProvider.notifier)
        .register(
          name: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
        ),
  );

  @override
  Widget build(BuildContext context) {
    final message = banner;
    return AuthPageFrame(
      title: 'Create an account',
      children: [
        if (message != null) ...[
          FormBanner(message: message),
          const SizedBox(height: Spacing.md),
        ],
        Form(
          key: formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                inputFormatters: [LengthLimitingTextInputFormatter(100)],
                validator: (v) => AuthValidators.required(v, 'your name'),
                decoration: InputDecoration(
                  labelText: 'Name',
                  errorText: serverError('name'),
                  errorMaxLines: 3,
                ),
              ),
              const SizedBox(height: Spacing.md),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.newUsername],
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
                helperText: 'At least 8 characters',
                autofillHint: AutofillHints.newPassword,
                validator: AuthValidators.newPassword,
                errorText: serverError('password'),
                onSubmitted: _register,
              ),
            ],
          ),
        ),
        const SizedBox(height: Spacing.lg),
        SubmitButton(
          label: 'Create account',
          submitting: submitting,
          onPressed: _register,
        ),
        const SizedBox(height: Spacing.sm),
        TextButton(
          onPressed: submitting
              ? null
              : () => context.pushReplacement(AuthRoute.login()),
          child: const Text('I already have an account'),
        ),
      ],
    );
  }
}
