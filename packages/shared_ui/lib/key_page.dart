/// The keys of the online services, that the user enters in the settings.
library;

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_theme.dart';
import 'confirm.dart';
import 'messages.dart';
import 'page_section.dart';
import 'text_link.dart';
import 'texts.dart';

/// A field of a [KeySection].
@immutable
class KeyField {
  const KeyField({
    required this.label,
    this.allowed,
    this.hidden = true,
  });

  /// The characters that the key can have. Null: all.
  final RegExp? allowed;

  /// Dots in place of the text, with a button that shows it.
  final bool hidden;

  final String label;
}

/// A page of the settings with the keys of the app, one section for each.
class KeyPage extends StatelessWidget {
  const KeyPage({
    super.key,
    required this.sections,
    required this.title,
    this.target,
  });

  final List<KeySection> sections;

  /// The service whose key is missing or refused: the page scrolls to its
  /// section, that blinks, and tells how to get a key. Null: none.
  final String? target;

  final String title;

  @override
  Widget build(BuildContext context) {
    return SectionPage(
      title: title,
      children: [
        for (final section in sections)
          _Section(
            section,
            isTarget: section.service == target,
          ),
      ],
    );
  }
}

/// The key of a service: what it gives, how to get it, and its fields. The app
/// keeps the key, and does not show it again.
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
  State<_Form> createState() {
    return _FormState();
  }
}

class _FormState extends State<_Form> {
  late final _texts = [
    for (final _ in widget.section.fields) TextEditingController(),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        for (final (index, field) in widget.section.fields.indexed)
          _KeyTextField(controller: _texts[index], field: field),
        const _Privacy(),
        ListenableBuilder(
          builder: (context, child) => SectionButton(
            icon: Icons.check,
            label: context.sharedTexts.save,
            main: true,
            onPressed: _texts.every((text) => text.text.trim().isNotEmpty) ? () => unawaited(_save()) : null,
          ),
          listenable: Listenable.merge(_texts),
        ),
      ],
    );
  }

  @override
  void dispose() {
    for (final text in _texts) {
      text.dispose();
    }
    super.dispose();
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
  State<_How> createState() {
    return _HowState();
  }
}

class _HowState extends State<_How> {
  late final _tap = TapGestureRecognizer()..onTap = () => unawaited(_open(context, widget.section.website));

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
      style: TextTheme.of(context).bodyMedium?.copyWith(color: colors.onSurfaceVariant),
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
  const _KeyState(
    this.text, {
    required this.isDone,
  });

  /// The user has nothing to do: a check.
  final bool isDone;

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
            style: TextTheme.of(context).bodySmall?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _KeyTextField extends StatefulWidget {
  const _KeyTextField({
    required this.controller,
    required this.field,
  });

  final TextEditingController controller;
  final KeyField field;

  @override
  State<_KeyTextField> createState() {
    return _KeyTextFieldState();
  }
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
                tooltip: _shown ? context.sharedTexts.hide : context.sharedTexts.show,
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

/// How the app keeps the key. Only with the fields: next to Remove, it reads as
/// a key that stays after the removal.
class _Privacy extends StatelessWidget {
  const _Privacy();

  @override
  Widget build(BuildContext context) {
    final grey = ColorScheme.of(context).onSurfaceVariant;
    return Padding(
      padding: const .symmetric(vertical: 4),
      child: Row(
        spacing: 8,
        children: [
          Icon(
            Icons.lock_outline,
            color: grey,
            size: 16,
          ),
          Expanded(
            child: Text(
              context.sharedTexts.keyPrivacy,
              style: TextTheme.of(context).bodySmall?.copyWith(color: grey),
            ),
          ),
        ],
      ),
    );
  }
}

/// Removes the key, after a question.
class _RemoveButton extends StatelessWidget {
  const _RemoveButton(
    this.section, {
    required this.onRemove,
  });

  final Future<void> Function() onRemove;
  final KeySection section;

  @override
  Widget build(BuildContext context) {
    return SectionButton(
      icon: Icons.delete_outline,
      label: context.sharedTexts.remove,
      onPressed: () => unawaited(_remove(context)),
    );
  }

  Future<void> _remove(BuildContext context) async {
    final KeySection(:loss, :service) = section;
    final messenger = ScaffoldMessenger.of(context);
    final texts = context.sharedTexts;
    final sure = await confirm(
      context,
      action: texts.remove,
      text: loss,
      title: texts.keyRemoveQuestion(service: service),
    );
    if (!sure) return;
    await onRemove();
    messenger.sayNow(texts.keyRemoved(service: service));
  }
}

/// The section of a service: what its key gives, then how to get one and its
/// fields, or the button that removes the key.
class _Section extends StatelessWidget {
  const _Section(
    this.section, {
    required this.isTarget,
  });

  final bool isTarget;
  final KeySection section;

  @override
  Widget build(BuildContext context) {
    final KeySection(:gifts, :onRemove, :service) = section;
    final texts = context.sharedTexts;
    // A refused key is set, and the user needs a new one.
    final isDone = onRemove != null && !isTarget;
    return PageSection(
      isTarget: isTarget,
      points: [for (final gift in gifts) SectionPoint(gift)],
      state: _KeyState(
        onRemove == null ? texts.keyNone : texts.keyKept,
        isDone: isDone,
      ),
      title: service,
      children: [
        if (!isDone) _How(section),
        switch (onRemove) {
          null => _Form(section),
          final onRemove => _RemoveButton(section, onRemove: onRemove),
        },
      ],
    );
  }
}

/// Opens [website] in the browser of the phone. With no browser, the message
/// has the address.
Future<void> _open(
  BuildContext context,
  Uri website,
) async {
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
