/// The texts of the shared widgets, and what a [MaterialApp] needs to show the
/// texts of an app in the language of the user.
library;

import 'package:material_ui/material_ui.dart';

import 'l10n/shared_texts.dart';

export 'l10n/shared_texts.dart';

/// The texts of the shared widgets and of Material. An app adds its own ones.
const sharedTextsDelegates = <LocalizationsDelegate<Object?>>[
  SharedTexts.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

extension SharedTextsOfContext on BuildContext {
  SharedTexts get sharedTexts {
    return SharedTexts.of(this);
  }
}
