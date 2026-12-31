/// Which app runs: the official one, or the dev one beside it on the phone.
library;

import 'package:flutter/services.dart';

/// True in the app that a computer builds (the flavor `dev`).
const isDevApp = appFlavor == 'dev';

/// The name that the user sees, for example `Podkast Dev` for the dev app.
String appTitle(String name) {
  return isDevApp ? '$name Dev' : name;
}
