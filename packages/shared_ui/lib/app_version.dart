/// The version of the app: see [appVersion].
library;

/// The version of the release, or `0.0.0+<commit>`, from the `local:` build
/// tasks (`--dart-define=APP_VERSION`); `dev` for other builds and tests.
const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: 'dev');
