/// One screen or one widget of Podkast, without the rest of the app.
library;

import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/texts.dart';
import 'package:shared_ui/app_theme.dart';

/// An app with only [screen], with the texts and the theme of Podkast.
Widget screenAlone(Widget screen) {
  return MaterialApp(
    home: screen,
    localizationsDelegates: podkastTextsDelegates,
    theme: appTheme(
      brightness: Brightness.light,
      seed: Colors.deepPurple,
    ),
  );
}
