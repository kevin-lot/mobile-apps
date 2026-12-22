# shellcheck shell=bash
# Sourced by the tasks that build a release (local:deploy-apk and local:package), after
# lib/version.sh. Not a task: mise runs only the executable files. The paths are in the folder of
# the app.

# Builds the release APK (arm64) of the dev app with the version of lib/version.sh.
build_release_apk() {
  flutter_build apk --flavor dev --target-platform android-arm64
}

# Builds the bundle of the official app, for Google Play: it makes the APK of each phone.
build_release_bundle() {
  flutter_build appbundle --flavor prod
}

# Runs flutter build in release mode, with the version of lib/version.sh.
flutter_build() {
  # No key of a user in the app: the user enters it in the settings.
  flutter build "$@" --build-name="${VERSION}" --build-number="${BUILD_NUMBER}" \
    --dart-define=APP_VERSION="${VERSION}" --release
}

# Prints the path of the release APK of the dev app.
release_apk_path() {
  echo "build/app/outputs/flutter-apk/app-dev-release.apk"
}

# Prints the path of the bundle of the official app.
release_bundle_path() {
  echo "build/app/outputs/bundle/prodRelease/app-prod-release.aab"
}
