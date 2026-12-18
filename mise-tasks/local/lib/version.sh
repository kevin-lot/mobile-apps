# shellcheck shell=bash
# Sourced by the tasks that build an APK: sets VERSION and BUILD_NUMBER from git. Not a task: mise
# runs only the executable files. Its test: lib/version.test.sh.

# The last release tag v<major>.<minor>.<patch>, as in generated:hardening:create-tag: a tagged
# commit is that version, a later one <version>-<commits since>-g<hash>, with -dirty when tracked
# files have changes. 0.0.0 before the first tag. The two apps have the same version.
RELEASE_FORM='^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$'
# The number of this run of the release. A build of a computer gets 99: the phone accepts it over
# the release, and accepts the next release over it.
BUILD="${GITHUB_RUN_ATTEMPT:-99}"
# grep fails when there is no release tag: this is not an error.
LAST_TAG="$(git tag --list 'v*' --merged HEAD \
  | { grep --extended-regexp "${RELEASE_FORM}" || true; } | sort --version-sort | tail --lines=1)"
VERSION="${LAST_TAG#v}"
VERSION="${VERSION:-0.0.0}"
IFS=. read -r MAJOR MINOR PATCH <<<"${VERSION}"
COMMITS="$(git rev-list --count "${LAST_TAG:+${LAST_TAG}..}HEAD")"
if ((COMMITS > 0)); then
  VERSION="${VERSION}-${COMMITS}-g$(git rev-parse --short HEAD)"
fi
if ! git diff --quiet HEAD; then
  VERSION="${VERSION}-dirty"
fi

# The build number (Android's versionCode, at most 2 100 000 000): 1.2.3 is 10020301 in its first
# run, and 10020399 on a computer. It grows with each release, so the phone accepts each one as an
# update.
if ((MAJOR > 209 || MINOR > 999 || PATCH > 99 || BUILD > 99)); then
  echo "Out of the range of the build number: ${VERSION} (build ${BUILD})" >&2
  exit 1
fi
# shellcheck disable=SC2034 # Read by the tasks that source this file.
BUILD_NUMBER=$((MAJOR * 10000000 + MINOR * 10000 + PATCH * 100 + BUILD))
