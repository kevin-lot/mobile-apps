/// The short messages at the bottom of the screen: see [Messages].
library;

import 'package:material_ui/material_ui.dart';

/// On the messenger and not on the context: the actions keep it over an
/// `await`, after which the screen can be gone.
extension Messages on ScaffoldMessengerState {
  /// Shows [text] after the messages that wait.
  void say(String text) {
    showSnackBar(SnackBar(content: Text(text)));
  }

  /// Shows [text] in place of the current message.
  void sayNow(String text) {
    hideCurrentSnackBar();
    say(text);
  }

  /// Shows [text] in place of the current message, with a button. Ends with the
  /// message: true for a tap on [undo].
  Future<bool> sayWithUndo(
    String text, {
    required String undo,
  }) async {
    var undone = false;
    hideCurrentSnackBar();
    final message = showSnackBar(
      SnackBar(
        action: SnackBarAction(
          label: undo,
          onPressed: () => undone = true,
        ),
        content: Text(text),
        // With an action, the default is to stay until a tap.
        persist: false,
      ),
    );
    // Not its reason: a message that comes during the exit changes it.
    await message.closed;
    return undone;
  }
}
