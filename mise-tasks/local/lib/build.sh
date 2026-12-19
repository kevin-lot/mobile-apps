# shellcheck shell=bash
# Sourced by the tasks that build the release APK (local:deploy-apk and local:package), after
# lib/version.sh. Not a task: mise runs only the executable files. The paths are in the folder of
# the app.

# Builds the release APK (arm64) of <flavor> with the version of lib/version.sh, in the folder of
# the app: dev is the app of a computer, prod the official one.
build_release_apk() {
  local flavor=$1
  # No key of a user in the APK: the user enters it in the settings.
  flutter build apk --build-name="${VERSION}" --build-number="${BUILD_NUMBER}" \
    --dart-define=APP_VERSION="${VERSION}" --flavor "${flavor}" --release \
    --target-platform android-arm64
}

# Prints the path of the release APK of <flavor>.
release_apk_path() {
  local flavor=$1
  echo "build/app/outputs/flutter-apk/app-${flavor}-release.apk"
}
