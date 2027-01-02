/// One widget, without an app.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/texts.dart';

/// An app with only [screen], with the shared texts.
Widget screenAlone(Widget screen) {
  return MaterialApp(home: screen, localizationsDelegates: sharedTextsDelegates);
}
