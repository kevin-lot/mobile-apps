# shellcheck shell=bash
# Test of lib/version.sh, in a temporary repository: `bash mise-tasks/local/lib/version.test.sh`.
# local:check runs it.
set -euo pipefail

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

commit() {
  git -c commit.gpgSign=false -c user.email=test@localhost -c user.name=Test \
    commit --allow-empty --message test --quiet
}

# Prints "<version> <build number>" of HEAD, for the run <attempt> of the CI, or on a computer.
describe() (
  # The CI that runs this test has its own number.
  unset GITHUB_RUN_ATTEMPT
  if [[ -n "${1:-}" ]]; then
    GITHUB_RUN_ATTEMPT="$1"
  fi
  # Gives VERSION and BUILD_NUMBER.
  # shellcheck source=mise-tasks/local/lib/version.sh
  source "${LIB_PATH}/version.sh"
  echo "${VERSION} ${BUILD_NUMBER}"
)

# The phone refuses a lower number: each build, in the order of the releases, has a higher one.
test_build_number_grows() {
  local attempt number previous=11001000 tag
  # The number of podkast-v1.10.1, the last release with the old form, then the first new tag.
  for tag in v1.110.0 v1.110.1 v1.110.99 v1.111.0 v1.999.99 v2.0.0 v10.0.0 v209.999.99; do
    commit
    git tag "${tag}"
    for attempt in 1 2 ""; do
      number="$(describe "${attempt}")"
      number="${number#* }"
      if ((number <= previous || number > 2100000000)); then
        echo "${tag}, run ${attempt:-of a computer}: ${number} after ${previous}" >&2
        exit 1
      fi
      previous="${number}"
    done
  done
}

test_out_of_range() {
  commit
  git tag v210.0.0
  if describe 1 >/dev/null 2>&1; then
    echo "v210.0.0 has a build number, and Android refuses it" >&2
    exit 1
  fi
}

test_version() {
  commit
  assert_equal "no tag" "$(describe 1)" "0.0.0-1-g$(git rev-parse --short HEAD) 1"
  git tag v1.2.3
  # These tags are not releases.
  git tag podkast-v9.0.0
  git tag v1.3.0-rc1
  assert_equal "release" "$(describe 1)" "1.2.3 10020301"
  assert_equal "second run" "$(describe 2)" "1.2.3 10020302"
  assert_equal "computer" "$(describe)" "1.2.3 10020399"
  commit
  assert_equal "later commit" "$(describe)" "1.2.3-1-g$(git rev-parse --short HEAD) 10020399"
  touch file
  git add file
  assert_equal "changes" "$(describe)" "1.2.3-1-g$(git rev-parse --short HEAD)-dirty 10020399"
  git rm --cached --quiet file
}

main() {
  cd "${TEST_PATH}"
  git init --quiet
  test_version
  test_build_number_grows
  test_out_of_range
  echo "lib/version.sh: passed"
}

main "$@"
