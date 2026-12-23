/// What the app does when the user leaves it and comes back.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The one place that follows the app: the stores and the player know nothing
/// of Flutter's life cycle.
AppLifecycleListener followAppLifecycle({
  required AsyncCallback refreshFeeds,
  required AsyncCallback rescanFolder,
  required AsyncCallback saveProgress,
}) => AppLifecycleListener(
  // Android can stop the app after each of these, with no other sign.
  onDetach: saveProgress,
  onHide: saveProgress,
  onInactive: saveProgress,
  onResume: () {
    refreshFeeds();
    rescanFolder();
  },
);
