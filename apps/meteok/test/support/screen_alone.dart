/// One screen or one widget of Meteok, without the rest of the app.
library;

import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/ui/app_logo.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:shared_ui/app_theme.dart';

/// An app with only [screen], with the texts and the themes of Meteok.
Widget screenAlone(Widget screen) {
  return MaterialApp(
    darkTheme: appTheme(
      brightness: Brightness.dark,
      seed: AppLogo.color,
    ),
    home: screen,
    localizationsDelegates: meteokTextsDelegates,
    theme: appTheme(
      brightness: Brightness.light,
      seed: AppLogo.color,
    ),
  );
}
