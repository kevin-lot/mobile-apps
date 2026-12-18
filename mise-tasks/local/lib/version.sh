# shellcheck shell=bash
# Sourced by the tasks that build an APK: sets VERSION and BUILD_NUMBER. Not a task: mise runs only
# the executable files. Its test: lib/version.test.sh.

# Only generated:hardening:create-tag chooses the version of a release: the CI gives it here. A pull
# request or a computer has none. The two apps have the same version.
VERSION="${RELEASE_VERSION:-0.0.0}"
# The number of this run of the release, and 99 outside the CI.
BUILD="${GITHUB_RUN_ATTEMPT:-99}"

# Without leading zeros: bash reads 08 as a wrong octal number.
if [[ ! "${VERSION}" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  echo "RELEASE_VERSION is not <major>.<minor>.<patch>: ${VERSION}" >&2
  exit 1
fi

# Higher than the number of each release: the phone accepts each build of a computer as an update
# of the dev app. Google Play accepts no higher versionCode.
# shellcheck disable=SC2034 # Read by the tasks that source this file.
BUILD_NUMBER=2100000000
if [[ -z "${RELEASE_VERSION:-}" ]]; then
  return
fi

# 1.2.3 is 10020301 in its first run. It grows with each release, so the phone accepts each one as an
# update.
IFS=. read -r MAJOR MINOR PATCH <<<"${VERSION}"
if ((MAJOR > 209 || MINOR > 999 || PATCH > 99 || BUILD > 99)); then
  echo "Out of the range of the build number: ${VERSION} (build ${BUILD})" >&2
  exit 1
fi
# shellcheck disable=SC2034 # Read by the tasks that source this file.
BUILD_NUMBER=$((MAJOR * 10000000 + MINOR * 10000 + PATCH * 100 + BUILD))
