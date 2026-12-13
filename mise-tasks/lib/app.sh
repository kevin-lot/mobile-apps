# shellcheck shell=bash
# Sourced first by the tasks of one app (local:deploy-apk, local:run-*). Not a
# task: mise runs only the executable files.

# The mise.toml of each app folder sets APP_DIR, APP_NAME and APP_PACKAGE.
# At the root, they are not set.
if [[ -z "${APP_DIR:-}" || -z "${APP_NAME:-}" || -z "${APP_PACKAGE:-}" ]]; then
  echo "Run this task in the folder of an app: cd apps/podkast" >&2
  exit 1
fi
# From a subfolder too: the paths of the tasks are in the app folder.
cd "${APP_DIR}" || exit 1
