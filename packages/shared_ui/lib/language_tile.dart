/// The choice of the language in the settings: see [LanguageTile].
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_language/app_language.dart';

import 'texts.dart';

/// The line "Language" of the settings. A tap opens the choice: the language of
/// the phone, or one of [languages]. With one language only, there is no line.
class LanguageTile extends StatefulWidget {
  const LanguageTile({super.key, this.languages = AppLanguage.offered});

  final List<AppLanguage> languages;

  @override
  State<LanguageTile> createState() => _LanguageTileState();
}

/// The [language] of an answer, null for the one of the phone. No answer at all
/// is a tap out of the dialog.
class _Answer {
  const _Answer(this.language);

  final AppLanguage? language;
}

class _LanguageTileState extends State<LanguageTile> {
  AppLanguage? _chosen;

  @override
  Widget build(BuildContext context) {
    if (widget.languages.length < 2) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.language),
      onTap: () => unawaited(_choose()),
      subtitle: Text(_label(_chosen)),
      title: Text(context.sharedTexts.language),
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.languages.length > 1) unawaited(_read());
  }

  Future<void> _choose() async {
    final answer = await showDialog<_Answer>(
      builder: (context) => SimpleDialog(
        title: Text(context.sharedTexts.language),
        children: [
          for (final language in [null, ...widget.languages])
            ListTile(
              onTap: () => Navigator.of(context).pop(_Answer(language)),
              selected: language == _chosen,
              title: Text(_label(language)),
              trailing: language == _chosen ? const Icon(Icons.check) : null,
            ),
        ],
      ),
      context: context,
    );
    if (answer == null) return;
    await AppLanguage.choose(answer.language);
    if (mounted) setState(() => _chosen = answer.language);
  }

  String _label(AppLanguage? language) =>
      language?.label ?? context.sharedTexts.phoneLanguage;

  Future<void> _read() async {
    final chosen = await AppLanguage.chosen();
    if (mounted) setState(() => _chosen = chosen);
  }
}
