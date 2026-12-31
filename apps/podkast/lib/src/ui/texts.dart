/// The texts of the app in the language of the user: `lib/l10n`.
library;

import 'package:flutter/widgets.dart';
import 'package:shared_language/app_language.dart';
import 'package:shared_ui/texts.dart';

import '../../l10n/podkast_texts.dart';

export '../../l10n/podkast_texts.dart';

/// What the app needs to show its texts.
const podkastTextsDelegates = <LocalizationsDelegate<Object?>>[
  PodkastTexts.delegate,
  ...sharedTextsDelegates,
];

extension PodkastTextsOfContext on BuildContext {
  PodkastTexts get texts {
    return PodkastTexts.of(this);
  }
}

/// The texts before the first screen, in the language that it will have.
PodkastTexts textsBeforeScreens() {
  return lookupPodkastTexts(
    basicLocaleListResolution(
      WidgetsBinding.instance.platformDispatcher.locales,
      AppLanguage.locales,
    ),
  );
}
