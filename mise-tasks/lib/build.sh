# shellcheck shell=bash
# Sourced by the tasks that build the release APK (local:deploy-apk and local:package), after
# lib/version.sh. Not a task: mise runs only the executable files. The paths are in the folder of
# the app.

# shellcheck disable=SC2034 # Read by the tasks that source this file.
RELEASE_APK_PATH="build/app/outputs/flutter-apk/app-release.apk"

# Builds the release APK (arm64) with the git version, in the folder of the app.
build_release_apk() {
  # No key of a user in the APK: the user enters it in the settings.
  flutter build apk --release --target-platform android-arm64 \
    --build-name="${VERSION}" --build-number="${BUILD_NUMBER}" \
    --dart-define=APP_VERSION="${VERSION}"
}
