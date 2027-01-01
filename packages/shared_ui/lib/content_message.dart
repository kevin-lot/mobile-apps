/// What a screen says when it has nothing to show: see [ContentMessage].
library;

import 'package:material_ui/material_ui.dart';

import 'texts.dart';

/// In place of the content, in its middle: what happens, and an [action] if one
/// can help.
class ContentMessage extends StatelessWidget {
  const ContentMessage({
    super.key,
    required this.icon,
    required this.text,
    this.action,
  });

  /// Data that could not be read: a new try.
  ContentMessage.failed({
    super.key,
    required VoidCallback onRetry,
    required this.text,
    this.icon = Icons.cloud_off,
  }) : action = TryAgainButton(onPressed: onRetry);

  final Widget? action;

  final IconData icon;

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      // A low place, for example above the keyboard, cuts nothing.
      child: SingleChildScrollView(
        padding: const .symmetric(horizontal: 32),
        primary: false,
        child: Column(
          mainAxisSize: .min,
          children: [
            Icon(icon, size: 48),
            const SizedBox(height: 16),
            Text(text, textAlign: .center),
            if (action case final action?) ...[
              const SizedBox(height: 16),
              action,
            ],
          ],
        ),
      ),
    );
  }
}

/// A [message] in the place that is left in a scroll view.
class SliverContentMessage extends StatelessWidget {
  const SliverContentMessage(
    this.message, {
    super.key,
  });

  final ContentMessage message;

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(hasScrollBody: false, child: message);
  }
}

/// Reads again the data that could not be read.
class TryAgainButton extends StatelessWidget {
  const TryAgainButton({
    super.key,
    required this.onPressed,
  });

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonal(
      onPressed: onPressed,
      child: Text(context.sharedTexts.tryAgain),
    );
  }
}
