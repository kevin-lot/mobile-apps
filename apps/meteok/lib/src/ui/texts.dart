/// The texts of the app in the language of the user: `lib/l10n`.
library;

import 'package:flutter/widgets.dart';
import 'package:shared_ui/texts.dart';

import '../../l10n/meteok_texts.dart';

export '../../l10n/meteok_texts.dart';

/// What the app needs to show its texts.
const meteokTextsDelegates = <LocalizationsDelegate<Object?>>[
  MeteokTexts.delegate,
  ...sharedTextsDelegates,
];

extension MeteokTextsOfContext on BuildContext {
  MeteokTexts get texts {
    return MeteokTexts.of(this);
  }
}
