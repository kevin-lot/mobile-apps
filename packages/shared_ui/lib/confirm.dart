/// The question before an action: see [confirm].
library;

import 'package:material_ui/material_ui.dart';

import 'texts.dart';

/// Asks before [action]. [cancel] is the text of the other button, "Cancel"
/// if null. False also for a tap out of the dialog.
Future<bool> confirm(
  BuildContext context, {
  required String action,
  required String text,
  required String title,
  String? cancel,
  IconData? icon,
}) async {
  return await showDialog<bool>(
        builder: (context) => AlertDialog(
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(cancel ?? context.sharedTexts.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(action),
            ),
          ],
          content: Text(text),
          icon: icon == null ? null : Icon(icon),
          title: Text(title),
        ),
        context: context,
      ) ??
      false;
}
