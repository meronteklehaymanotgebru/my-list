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

final saveErrorProvider = NotifierProvider<SaveErrorNotifier, SaveError?>(
  SaveErrorNotifier.new,
);
