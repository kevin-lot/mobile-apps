/// The question before an action: see [confirm].
library;

import 'package:material_ui/material_ui.dart';

/// Asks before [action]. False also for a tap out of the dialog.
Future<bool> confirm(
  BuildContext context, {
  required String action,
  required String text,
  required String title,
  String cancel = 'Cancel',
  IconData? icon,
}) async =>
    await showDialog<bool>(
      builder: (context) => AlertDialog(
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancel),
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
