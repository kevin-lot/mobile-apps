/// The choice of the language in the settings: see [LanguageTile].
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_language/app_language.dart';

import 'choice_tile.dart';
import 'texts.dart';

/// The line "Language" of the settings. A tap opens the choice: the language of
/// the phone, or one of [AppLanguage].
class LanguageTile extends StatefulWidget {
  const LanguageTile({super.key});

  @override
  State<LanguageTile> createState() {
    return _LanguageTileState();
  }
}

class _LanguageTileState extends State<LanguageTile> {
  AppLanguage? _chosen;

  @override
  Widget build(BuildContext context) {
    return ChoiceTile<AppLanguage?>(
      choices: const [null, ...AppLanguage.values],
      icon: Icons.language,
      label: (language) => language?.label ?? context.sharedTexts.phoneLanguage,
      onChosen: (language) => unawaited(_choose(language)),
      title: context.sharedTexts.language,
      value: _chosen,
    );
  }

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _choose(AppLanguage? language) async {
    await AppLanguage.choose(language);
    if (mounted) setState(() => _chosen = language);
  }

  Future<void> _read() async {
    final chosen = await AppLanguage.chosen();
    if (mounted) setState(() => _chosen = chosen);
  }
}
