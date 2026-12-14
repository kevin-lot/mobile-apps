/// The keys of the online services, that the user enters in the settings.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The form of a key: Save when each field has a text, and Remove when there
/// is a key to remove. The app keeps the key.
class KeyDialog extends StatefulWidget {
  const KeyDialog({
    super.key,
    required this.fields,
    required this.help,
    required this.onRemove,
    required this.onSave,
    required this.title,
  });

  final List<KeyField> fields;

  /// Where the user gets the key.
  final String help;

  /// Null with no key to remove.
  final Future<void> Function()? onRemove;

  /// Gets the text of each field, in the order of [fields].
  final Future<void> Function(List<String> values) onSave;

  final String title;

  @override
  State<KeyDialog> createState() => _KeyDialogState();

  /// Opens the form over the page of [context].
  Future<void> show(BuildContext context) =>
      showDialog<void>(builder: (_) => this, context: context);
}

/// A field of a [KeyDialog].
@immutable
class KeyField {
  const KeyField({
    required this.label,
    required this.value,
    this.allowed,
    this.hidden = true,
  });

  /// The characters that the key can have. Null: all.
  final RegExp? allowed;

  /// Dots in place of the text, with a button that shows it.
  final bool hidden;

  final String label;

  /// The text now, or null.
  final String? value;
}

/// A key in the settings, and if it is set. A tap opens its [form].
class KeyTile extends StatelessWidget {
  const KeyTile({
    super.key,
    required this.form,
    required this.status,
    required this.title,
  });

  /// Makes the [KeyDialog], with the key of the moment.
  final KeyDialog Function() form;

  /// "Set", or "Not set" and what is missing without the key.
  final String status;

  final String title;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.key),
    onTap: () => unawaited(form().show(context)),
    subtitle: Text(status),
    title: Text(title),
  );
}

class _KeyDialogState extends State<KeyDialog> {
  late final _texts = [
    for (final field in widget.fields) TextEditingController(text: field.value),
  ];

  @override
  Widget build(BuildContext context) => AlertDialog(
    actions: [
      if (widget.onRemove case final remove?)
        TextButton(
          onPressed: () => _closeAfter(remove),
          child: const Text('Remove'),
        ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      ListenableBuilder(
        builder: (context, child) => FilledButton(
          onPressed: _texts.every((text) => text.text.trim().isNotEmpty)
              ? () => _closeAfter(_save)
              : null,
          child: child,
        ),
        listenable: Listenable.merge(_texts),
        child: const Text('Save'),
      ),
    ],
    content: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        spacing: 8,
        children: [
          Padding(padding: const .only(bottom: 8), child: Text(widget.help)),
          for (final (index, field) in widget.fields.indexed)
            _KeyTextField(controller: _texts[index], field: field),
        ],
      ),
    ),
    title: Text(widget.title),
  );

  @override
  void dispose() {
    for (final text in _texts) {
      text.dispose();
    }
    super.dispose();
  }

  Future<void> _closeAfter(Future<void> Function() action) async {
    await action();
    // Closed during the action, by Cancel or a second tap: a pop would close
    // the page under the form.
    if (!mounted || !(ModalRoute.isCurrentOf(context) ?? false)) return;
    Navigator.of(context).pop();
  }

  Future<void> _save() => widget.onSave([for (final text in _texts) text.text]);
}

class _KeyTextField extends StatefulWidget {
  const _KeyTextField({required this.controller, required this.field});

  final TextEditingController controller;
  final KeyField field;

  @override
  State<_KeyTextField> createState() => _KeyTextFieldState();
}

class _KeyTextFieldState extends State<_KeyTextField> {
  late var _shown = !widget.field.hidden;

  @override
  Widget build(BuildContext context) {
    final KeyField(:allowed, :hidden, :label) = widget.field;
    return TextField(
      autocorrect: false,
      controller: widget.controller,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: hidden
            ? IconButton(
                icon: Icon(_shown ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _shown = !_shown),
                tooltip: _shown ? 'Hide' : 'Show',
              )
            : null,
      ),
      enableSuggestions: false,
      inputFormatters: [
        if (allowed != null) FilteringTextInputFormatter.allow(allowed),
      ],
      obscureText: !_shown,
    );
  }
}
