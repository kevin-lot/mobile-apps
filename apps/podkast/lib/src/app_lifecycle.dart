/// What the app does when the user leaves it and comes back.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Follows the app for the services: the stores and the player know nothing of
/// Flutter's life cycle.
AppLifecycleListener followAppLifecycle({
  required AsyncCallback refreshFeeds,
  required AsyncCallback rescanFolder,
  required AsyncCallback saveProgress,
}) {
  return AppLifecycleListener(
    // Android can stop the app after each of these, with no other sign.
    onDetach: saveProgress,
    onHide: saveProgress,
    onInactive: saveProgress,
    onResume: () {
      refreshFeeds();
      rescanFolder();
    },
  );
}
