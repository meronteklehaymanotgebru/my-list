import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/save_error.dart';
import '../../core/spacing.dart';

/// Shows a snackbar whenever something fails to save, on whichever page is
/// open. Wrap the whole app in it.
class SaveErrorListener extends ConsumerWidget {
  const SaveErrorListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(saveErrorProvider, (_, error) {
      if (error == null) return;
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            backgroundColor: colors.errorContainer,
            content: Row(
              children: [
                Icon(Icons.error_outline, color: colors.onErrorContainer),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: Text(
                    error.message,
                    style: TextStyle(color: colors.onErrorContainer),
                  ),
                ),
              ],
            ),
          ),
        );
    });
    return child;
  }
}
