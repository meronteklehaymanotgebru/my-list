import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Something could not be saved. Every report is a new object, so the same
/// message twice in a row still reaches the listener.
class SaveError {
  SaveError(this.message);

  final String message;
}

class SaveErrorNotifier extends Notifier<SaveError?> {
  @override
  SaveError? build() => null;

  void report(String message) => state = SaveError(message);
}

/// Where a failed save is announced. `SaveErrorListener` shows it as a
/// snackbar.
final saveErrorProvider = NotifierProvider<SaveErrorNotifier, SaveError?>(
  SaveErrorNotifier.new,
);
