# shellcheck shell=bash
# Test of lib/version.sh: `bash mise-tasks/local/lib/version.test.sh`. local:check runs it.
set -o errexit -o nounset -o pipefail

LIB_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_PATH="$(mktemp --directory)"
trap 'rm --force --recursive "${TEST_PATH}"' EXIT

# Stops unless <actual> is <expected>.
assert_equal() {
  local actual="$2" expected="$3" name="$1"
  if [[ "${actual}" == "${expected}" ]]; then
    return
  fi
  echo "${name}: ${actual}, and not ${expected}" >&2
  exit 1
}

# Stops unless version.sh refuses RELEASE_VERSION <version>.
assert_refused() {
  local version="$1"
  if describe "${version}" 1 >/dev/null 2>&1; then
    echo "${version} has a build number" >&2
    exit 1
  fi
}

# Goes into a new repository with a tag and a commit: no tag gives the version.
create_test_repository() {
  local name
  cd "${TEST_PATH}"
  # A git hook of the project can export GIT_DIR: the test repository would be the project.
  for name in $(git rev-parse --local-env-vars); do
    unset "${name}"
  done
  git init --quiet
  # A signature of the global git config can fail or ask for a passphrase.
  git -c commit.gpgSign=false -c user.email=test@example.com -c user.name=test commit \
    --allow-empty --message=test --quiet
  git -c tag.gpgSign=false tag v9.9.9
}

# Prints "<version> <build number>" for RELEASE_VERSION <version>, in the run <attempt> of the CI.
# Without <version>, RELEASE_VERSION is not set. Without <attempt>, the build is on a computer.
describe() (
  # The CI that runs this test has its own values.
  unset GITHUB_RUN_ATTEMPT RELEASE_VERSION
  if (($# > 0)); then
    RELEASE_VERSION="$1"
  fi
  if [[ -n "${2:-}" ]]; then
    GITHUB_RUN_ATTEMPT="$2"
  fi
  # Gives VERSION and BUILD_NUMBER.
  # shellcheck source=mise-tasks/local/lib/version.sh
  source "${LIB_PATH}/version.sh"
  echo "${VERSION} ${BUILD_NUMBER}"
)

# The phone refuses a lower number: each build, in the order of the releases, has a higher one.
test_build_number_grows() {
  local attempt number previous=11001000 version
  # The number of podkast-v1.10.1, the last release with the old form, then the first new version.
  for version in 1.110.0 1.110.1 1.110.99 1.111.0 1.999.99 2.0.0 10.0.0 209.999.99; do
    for attempt in 1 2 ""; do
      number="$(describe "${version}" "${attempt}")"
      number="${number#* }"
      if ((number <= previous || number >= 2100000000)); then
        echo "${version}, run ${attempt:-of a computer}: ${number} after ${previous}" >&2
        exit 1
      fi
      previous="${number}"
    done
  done
}

# A build with no release is above each release: the dev app on the phone accepts it as an update.
# Its version shows the commit.
test_no_release() {
  local commit
  commit="$(git rev-parse --short HEAD)"
  assert_equal "computer" "$(describe)" "0.0.0+${commit} 2100000000"
  assert_equal "pull request" "$(describe "" 1)" "0.0.0+${commit} 2100000000"
}

test_refused() {
  assert_refused 1.08.0
  assert_refused 1.1000.0
  assert_refused 1.2
  assert_refused 1.2.100
  assert_refused 210.0.0
  assert_refused 9223372036854775808.0.0
  assert_refused v1.2.3
  if describe 1.2.3 100 >/dev/null 2>&1; then
    echo "run 100 has a build number" >&2
    exit 1
  fi
}

test_release() {
  assert_equal "release" "$(describe 1.2.3 1)" "1.2.3 10020301"
  assert_equal "second run" "$(describe 1.2.3 2)" "1.2.3 10020302"
  assert_equal "computer" "$(describe 1.2.3)" "1.2.3 10020399"
}

main() {
  create_test_repository
  test_release
  test_no_release
  test_build_number_grows
  test_refused
  echo "lib/version.sh: passed"
}

main "$@"
