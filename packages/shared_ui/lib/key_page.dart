/// The keys of the online services, that the user enters in the settings.
library;

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_theme.dart';
import 'confirm.dart';
import 'layout.dart';
import 'messages.dart';
import 'section_card.dart';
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

/// A page of the settings with the keys of the app, one section for each.
class KeyPage extends StatelessWidget {
  const KeyPage({
    super.key,
    required this.privacy,
    required this.sections,
    required this.title,
    this.target,
  });

  /// How the app keeps the keys.
  final String privacy;

  final List<KeySection> sections;

  /// The service whose key is missing or refused: the page scrolls to its
  /// section, its card blinks, and the steps show. Null: none.
  final String? target;

  final String title;

  @override
  Widget build(BuildContext context) => CardPage(
    title: title,
    children: [
      for (final section in sections)
        _Section(section, isTarget: section.service == target),
      _Privacy(privacy),
    ],
  );
}

/// The key of a service: what it gives, how to get it, and its fields. The app
/// keeps the key.
@immutable
class KeySection {
  const KeySection({
    required this.fields,
    required this.gifts,
    required this.how,
    required this.loss,
    required this.onRemove,
    required this.onSave,
    required this.service,
    required this.website,
  });

  final List<KeyField> fields;

  /// What the service gives to the app, one short line for each.
  final List<String> gifts;

  /// How to get the key. `website` is the text of the link to [website].
  final String Function({required String website}) how;

  /// What the app does with no key: the question before Remove tells it.
  final String loss;

  /// Null with no key to remove.
  final Future<void> Function()? onRemove;

  /// Gets the text of each field, in the order of [fields].
  final Future<void> Function(List<String> values) onSave;

  /// The name of the service.
  final String service;

  final Uri website;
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: 8,
    children: [
      for (final (index, field) in widget.section.fields.indexed)
        _KeyTextField(controller: _texts[index], field: field),
      ListenableBuilder(
        builder: (context, child) => CardButton(
          icon: Icons.check,
          label: context.sharedTexts.save,
          main: true,
          onPressed: _texts.every((text) => text.text.trim().isNotEmpty)
              ? () => unawaited(_save())
              : null,
        ),
        listenable: Listenable.merge(_texts),
      ),
      if (widget.section.onRemove case final remove?)
        CardButton(
          icon: Icons.delete_outline,
          label: context.sharedTexts.remove,
          onPressed: () => unawaited(_remove(remove)),
        ),
    ],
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

/// How to get the key, with the link to the website in the sentence.
class _How extends StatefulWidget {
  const _How(this.section);

  final KeySection section;

  @override
  State<_How> createState() => _HowState();
}

class _HowState extends State<_How> {
  late final _tap = TapGestureRecognizer()
    ..onTap = () => unawaited(_open(context, widget.section.website));

  @override
  Widget build(BuildContext context) {
    final KeySection(:how, :service) = widget.section;
    final colors = ColorScheme.of(context);
    final link = context.sharedTexts.keyWebsite(service: service);
    final text = how(website: link);
    final start = text.indexOf(link);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text.substring(0, start)),
          TextSpan(
            recognizer: _tap,
            style: TextStyle(
              color: colors.primary,
              decoration: .underline,
              decorationColor: colors.primary,
            ),
            text: link,
          ),
          TextSpan(text: text.substring(start + link.length)),
        ],
      ),
      style: TextTheme.of(context).bodyMedium
          ?.copyWith(color: colors.onSurfaceVariant),
    );
  }

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }
}

/// If the app has the key, at the right of the name of the service.
class _KeyState extends StatelessWidget {
  const _KeyState(this.text, {required this.isDone});

  /// The user has nothing to do: a check.
  final bool isDone;

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    // As the text of a link: at the margin.
    padding: const .only(right: TextLink.inset),
    child: Row(
      spacing: 4,
      children: [
        if (isDone)
          Icon(
            Icons.check_circle,
            color: AppColors.of(context).brand,
            size: 16,
          ),
        Text(
          text,
          style: TextTheme.of(context).bodySmall
              ?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
        ),
      ],
    ),
  );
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

/// The line under the cards: how the app keeps the keys.
class _Privacy extends StatelessWidget {
  const _Privacy(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final grey = ColorScheme.of(context).onSurfaceVariant;
    return Padding(
      padding: const .fromLTRB(screenMargin, 4, screenMargin, screenMargin),
      child: Row(
        spacing: 8,
        children: [
          Icon(Icons.lock_outline, color: grey, size: 16),
          Expanded(
            child: Text(
              text,
              style: TextTheme.of(context).bodySmall?.copyWith(color: grey),
            ),
          ),
        ],
      ),
    );
  }
}

/// The card of a service: what its key gives and how to get one, until the app
/// has it, then only the fields.
class _Section extends StatelessWidget {
  const _Section(this.section, {required this.isTarget});

  final bool isTarget;
  final KeySection section;

  @override
  Widget build(BuildContext context) {
    final KeySection(:gifts, :onRemove, :service) = section;
    final texts = context.sharedTexts;
    // A refused key is set, and the user needs a new one.
    final isDone = onRemove != null && !isTarget;
    return SectionCard(
      isTarget: isTarget,
      points: [
        if (!isDone)
          for (final gift in gifts) CardPoint(gift),
      ],
      state: _KeyState(
        onRemove == null ? texts.keyNone : texts.keyKept,
        isDone: isDone,
      ),
      title: service,
      children: isDone
          ? [_Form(section)]
          : [
              _Step(1, title: texts.keyCreate, child: _How(section)),
              _Step(2, title: texts.keyPaste, child: _Form(section)),
            ],
    );
  }
}

/// A step to get a key, after its [number].
class _Step extends StatelessWidget {
  const _Step(this.number, {required this.title, required this.child});

  final Widget child;
  final int number;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final styles = TextTheme.of(context);
    return Padding(
      padding: const .only(top: 12),
      child: Row(
        crossAxisAlignment: .start,
        spacing: 12,
        children: [
          CircleAvatar(
            backgroundColor: colors.secondaryContainer,
            foregroundColor: colors.onSecondaryContainer,
            radius: 12,
            child: Text('$number', style: styles.labelMedium),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 8,
              children: [
                Text(title, style: styles.titleSmall),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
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
