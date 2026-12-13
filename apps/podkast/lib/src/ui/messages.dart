/// The short messages at the bottom of the screen: see [Messages].
library;

import 'package:material_ui/material_ui.dart';

/// On the messenger and not on the context: the actions keep it over an
/// `await`, after which the screen can be gone.
extension Messages on ScaffoldMessengerState {
  /// Shows [text] after the messages that wait.
  void say(String text) => showSnackBar(SnackBar(content: Text(text)));

  /// Shows [text] in place of the current message.
  void sayNow(String text) {
    hideCurrentSnackBar();
    say(text);
  }
}
