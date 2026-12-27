/// The keys of the online services, that the user enters in the settings.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'blinking_target.dart';
import 'confirm.dart';
import 'explanation.dart';
import 'layout.dart';
import 'messages.dart';
import 'section_heading.dart';
import 'text_link.dart';
import 'texts.dart';

/// A field of a [KeySection].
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

  /// The text that the app keeps, or null.
  final String? value;
}

/// A thing that a service gives to the app with its key.
@immutable
class KeyGift {
  const KeyGift({required this.icon, required this.text, required this.title});

  final IconData icon;
  final String text;
  final String title;
}

/// A page of the settings with the keys of the app, one section for each.
class KeyPage extends StatelessWidget {
  const KeyPage({
    super.key,
    required this.sections,
    required this.text,
    required this.title,
    this.target,
  });

  final List<KeySection> sections;

  /// The service whose key is missing or refused: the page scrolls to its
  /// section, its title blinks, and the steps show. Null: none.
  final String? target;

  /// What the app does with the keys.
  final String text;

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    // Not a lazy list: the target must exist before the page scrolls to it.
    body: SingleChildScrollView(
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Explanation(text),
            for (final section in sections)
              _Section(section, isTarget: section.service == target),
          ],
        ),
      ),
    ),
  );
}

/// The key of a service: what it gives, how to get it, and its fields. The app
/// keeps the key.
@immutable
class KeySection {
  const KeySection({
    required this.fields,
    required this.gifts,
    required this.loss,
    required this.onRemove,
    required this.onSave,
    required this.service,
    required this.steps,
    required this.text,
    required this.website,
  });

  final List<KeyField> fields;

  final List<KeyGift> gifts;

  /// What the app does with no key: the question before Remove tells it.
  final String loss;

  /// Null with no key to remove.
  final Future<void> Function()? onRemove;

  /// Gets the text of each field, in the order of [fields].
  final Future<void> Function(List<String> values) onSave;

  /// The name of the service.
  final String service;

  /// How to get the key, on [website].
  final List<KeyStep> steps;

  /// What the service is.
  final String text;

  final Uri website;
}

/// A step to get a key.
@immutable
class KeyStep {
  const KeyStep(this.title, {this.text});

  final String? text;
  final String title;
}

class _Form extends StatefulWidget {
  const _Form(this.section);

  final KeySection section;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _texts = [
    for (final field in widget.section.fields)
      TextEditingController(text: field.value),
  ];

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .fromLTRB(screenMargin, 0, screenMargin, 8),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        for (final (index, field) in widget.section.fields.indexed)
          _KeyTextField(controller: _texts[index], field: field),
        Wrap(
          alignment: .end,
          spacing: 8,
          children: [
            if (widget.section.onRemove case final remove?)
              OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: Text(context.sharedTexts.remove),
                onPressed: () => unawaited(_remove(remove)),
              ),
            ListenableBuilder(
              builder: (context, child) => FilledButton.tonalIcon(
                icon: const Icon(Icons.check),
                label: Text(context.sharedTexts.save),
                onPressed: _texts.every((text) => text.text.trim().isNotEmpty)
                    ? () => unawaited(_save())
                    : null,
              ),
              listenable: Listenable.merge(_texts),
            ),
          ],
        ),
      ],
    ),
  );

  /// The app keeps another key: the fields show it. The other changes of the
  /// page keep what the user types.
  @override
  void didUpdateWidget(_Form oldWidget) {
    super.didUpdateWidget(oldWidget);
    for (final (index, field) in widget.section.fields.indexed) {
      if (field.value == oldWidget.section.fields[index].value) continue;
      _texts[index].text = field.value ?? '';
    }
  }

  @override
  void dispose() {
    for (final text in _texts) {
      text.dispose();
    }
    super.dispose();
  }

  Future<void> _remove(Future<void> Function() remove) async {
    final KeySection(:loss, :service) = widget.section;
    final messenger = ScaffoldMessenger.of(context);
    final texts = context.sharedTexts;
    final sure = await confirm(
      context,
      action: texts.remove,
      text: loss,
      title: texts.keyRemoveQuestion(service: service),
    );
    if (!sure) return;
    await remove();
    messenger.sayNow(texts.keyRemoved(service: service));
  }

  Future<void> _save() async {
    final KeySection(:onSave, :service) = widget.section;
    final messenger = ScaffoldMessenger.of(context);
    final texts = context.sharedTexts;
    FocusScope.of(context).unfocus();
    await onSave([for (final text in _texts) text.text]);
    messenger.sayNow(texts.keySaved(service: service));
  }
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
                tooltip: _shown
                    ? context.sharedTexts.hide
                    : context.sharedTexts.show,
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

/// A line of a list of the page: [leading] is an icon, or the number of a step.
class _Line extends StatelessWidget {
  const _Line({required this.leading, required this.text, required this.title});

  final Widget leading;
  final String? text;
  final String title;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: leading,
    subtitle: switch (text) {
      final text? => Text(text),
      null => null,
    },
    title: Text(title),
    visualDensity: .compact,
  );
}

class _Section extends StatelessWidget {
  const _Section(this.section, {required this.isTarget});

  final bool isTarget;
  final KeySection section;

  @override
  Widget build(BuildContext context) {
    final KeySection(:gifts, :onRemove, :service, :steps, :text, :website) =
        section;
    final heading = SectionHeading(service);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        isTarget ? BlinkingTarget(child: heading) : heading,
        Explanation(text),
        _SmallHeading(context.sharedTexts.keyGives),
        for (final KeyGift(:icon, :text, :title) in gifts)
          _Line(leading: Icon(icon), text: text, title: title),
        // A refused key is set, and the user needs a new one.
        if (onRemove == null || isTarget) ...[
          _SmallHeading(
            context.sharedTexts.keyGet,
            action: TextLink(
              context.sharedTexts.openWebsite,
              onPressed: () => unawaited(_open(context, website)),
            ),
          ),
          for (final (index, KeyStep(:text, :title)) in steps.indexed)
            _Line(leading: _StepNumber(index + 1), text: text, title: title),
        ],
        _Form(section),
      ],
    );
  }
}

/// The title of a part of a section, with its [action] at the right.
class _SmallHeading extends StatelessWidget {
  const _SmallHeading(this.title, {this.action});

  final Widget? action;
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    // The text of the link is at the margin; its tap area goes past it.
    padding: const .only(
      left: screenMargin,
      right: screenMargin - TextLink.inset,
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextTheme.of(context).labelLarge
                ?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
          ),
        ),
        ?action,
      ],
    ),
  );
}

/// The number of a step, in the place and the grey of an icon.
class _StepNumber extends StatelessWidget {
  const _StepNumber(this.number);

  final int number;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 24,
    child: Text(
      '$number',
      style: TextTheme.of(context).titleMedium
          ?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
      textAlign: .center,
    ),
  );
}

/// Opens [website] in the browser of the phone. With no browser, the message
/// has the address.
Future<void> _open(BuildContext context, Uri website) async {
  final messenger = ScaffoldMessenger.of(context);
  final texts = context.sharedTexts;
  if (await _opened(website)) return;
  messenger.sayNow(texts.browserFailed(address: '$website'));
}

Future<bool> _opened(Uri website) async {
  try {
    return await launchUrl(website, mode: .externalApplication);
  } on PlatformException catch (e) {
    debugPrint('Website not open: ${e.message}');
    return false;
  }
}
