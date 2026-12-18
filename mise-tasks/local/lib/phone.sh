# shellcheck shell=bash
# Sourced by the tasks that put the app on the phone (local:deploy-apk and
# local:run-profile), after lib/app.sh. Not a task: mise runs only the
# executable files.

# Prints the versionCode of the app on the phone <serial>, or nothing.
installed_build() {
  local serial=$1
  # adb has no long form of -s.
  adb -s "${serial}" shell dumpsys package "${APP_PACKAGE}" \
    | sed --quiet --regexp-extended 's/.*versionCode=([0-9]+).*/\1/p' | head --lines=1
}

# Prints the serial of the one ready phone. Else it prints nothing, and the
# reason on stderr.
phone_serial() {
  local count serials
  if ! command -v adb >/dev/null; then
    echo "No adb on this computer" >&2
    return
  fi
  # An unauthorized or offline phone is not ready: its state is not "device".
  serials=$(adb devices | awk '$2 == "device" { print $1 }')
  count=$(grep --count . <<<"${serials}" || true)
  if ((count == 0)); then
    echo "No phone connected, or debugging not allowed" >&2
    return
  fi
  if ((count > 1)); then
    echo "More than one phone connected" >&2
    return
  fi
  echo "${serials}"
}
