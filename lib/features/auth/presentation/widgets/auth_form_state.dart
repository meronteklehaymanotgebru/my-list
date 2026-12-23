import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';

/// What the login and register pages have in common: running the request,
/// the waiting state, and showing what the server said.
mixin AuthFormState<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final formKey = GlobalKey<FormState>();

  static const _fields = {'name', 'email', 'password'};

  bool submitting = false;

  /// Validation messages from the server, by field.
  Map<String, List<String>> serverErrors = const {};

  /// A message that belongs to no field (offline, too many tries, ...).
  String? banner;

  String? serverError(String field) => serverErrors[field]?.firstOrNull;

  /// Checks the form, runs [action], and closes the page when it worked.
  Future<void> submit(Future<void> Function() action) async {
    if (submitting || !formKey.currentState!.validate()) return;
    setState(() {
      submitting = true;
      serverErrors = const {};
      banner = null;
    });
    try {
      await action();
      if (mounted) context.pop();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        submitting = false;
        serverErrors = error.errors;
        banner = _bannerFor(error);
      });
    } on Exception {
      if (!mounted) return;
      setState(() {
        submitting = false;
        banner = "Couldn't save your login on this phone. Please try again.";
      });
    }
  }

  String? _bannerFor(ApiException error) {
    if (error.code != 'validation_failed') return error.userMessage;
    // Field messages show under their fields. Anything else goes up here.
    final other = error.errors.entries
        .where((e) => !_fields.contains(e.key) && e.value.isNotEmpty)
        .firstOrNull;
    if (other != null) return other.value.first;
    return error.errors.isEmpty ? error.userMessage : null;
  }
}
