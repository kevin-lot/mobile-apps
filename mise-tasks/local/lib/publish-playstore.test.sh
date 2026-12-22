# shellcheck shell=bash
# Test of local:publish-playstore, with a false curl:
# `bash mise-tasks/local/lib/publish-playstore.test.sh`.
# local:check runs it.
set -o errexit -o nounset -o pipefail

TASK_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/publish-playstore"
TEST_PATH="$(mktemp --directory)"
trap 'rm --force --recursive "${TEST_PATH}"' EXIT

# Writes a curl that logs its arguments, then answers as Google Play. It fails on the URL that
# contains FAIL_ON.
create_false_curl() {
  mkdir "${TEST_PATH}/bin"
  cat >"${TEST_PATH}/bin/curl" <<'CURL'
#!/usr/bin/env bash
echo "$*" >>calls
url="${*: -1}"
if [[ -n "${FAIL_ON:-}" && "${url}" == *"${FAIL_ON}"* ]]; then
  echo "the reason of Google"
  exit 22
fi
case "${url}" in
  */bundles*) echo '{"versionCode": 10020301}' ;;
  */edits) echo '{"id": "edit1"}' ;;
esac
CURL
  chmod +x "${TEST_PATH}/bin/curl"
}

fail() {
  echo "publish-playstore: $1" >&2
  exit 1
}

publish() {
  rm --force calls
  PATH="${TEST_PATH}/bin:${PATH}" PLAYSTORE_ACCESS_TOKEN=secret-token \
    "${TASK_PATH}" "$@" >output 2>&1
}

test_error_stops_before_commit() {
  local url
  for url in /edits /bundles /tracks/; do
    if FAIL_ON="${url}" publish meteok; then
      fail "an error of ${url} is a success"
    fi
    if grep --quiet :commit calls; then
      fail "a commit after an error of ${url}"
    fi
    grep --quiet 'the reason of Google' output || fail "no reason for an error of ${url}"
  done
}

test_missing_bundle() {
  if publish other; then
    fail "an app with no bundle is a success"
  fi
  if [[ -e calls ]]; then
    fail "a call with no bundle"
  fi
}

test_publish() {
  publish meteok || fail "$(cat output)"
  grep --quiet 'applications/me.kevinlot.meteok/edits/edit1:commit$' calls || fail "no commit"
  grep --quiet 'dist/meteok-1.2.3.aab' calls || fail "no bundle"
  grep --quiet '"10020301"' calls || fail "no version code in the track"
  if grep --quiet secret-token calls output; then
    fail "the token is on a command line or in the log"
  fi
}

main() {
  cd "${TEST_PATH}"
  mkdir dist
  touch dist/meteok-1.2.3.aab dist/podkast-1.2.3.aab
  create_false_curl
  test_publish
  test_error_stops_before_commit
  test_missing_bundle
  echo "publish-playstore: passed"
}

main "$@"
