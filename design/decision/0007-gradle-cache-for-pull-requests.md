# 0007. A Gradle cache for the pull requests only
- Date: 2026-12-15
- Status: accepted

## Context
The job `package` of the CI builds the two APKs with no cache:
[decision 0003](0003-release-for-each-commit.md) wants the files of a release
to come only from its commit. Thus each run downloads all the Gradle files:
the Android Gradle plugin, Kotlin and the plugins of Flutter.

Maven Central limits the downloads of one address, and the runners of GitHub
share their addresses. A run can get `429 Too Many Requests`, and the job
fails. The two first runs of pull request #87 failed so.

## Decision
- A pull request reads a Gradle cache (`~/.gradle/caches` and
  `~/.gradle/wrapper`): its own cache, or if not, the one of `main`.
- A release (`main`) reads no cache. After its build, it writes the Gradle
  files that it downloaded, for the pull requests.
- The key is the hash of the files that set the Gradle files: the
  `*.gradle.kts`, the `gradle-wrapper.properties`, `mise.lock` (Flutter) and
  `pubspec.lock` (the plugins). A pull request that changes them writes a new
  cache, for itself only.

GitHub keeps a cache in the scope of the branch that wrote it. A pull request
reads its own scope and the one of `main`. `main` and the other pull requests
do not see the cache of a pull request. Thus a pull request cannot change the
files of a release.

## Other options
- No cache, as before: the pull requests keep failing on the 429.
- `main` reads and writes the cache: a release then has files that do not
  come from its commit.
- `gradle/actions/setup-gradle`: `actions/cache` does the same, and the
  repository already pins it. Its `enhanced` provider, which writes with no
  read, is not open source.
- A retry on the 429: it hides the problem, and a run takes longer.

## Consequences
- A release can still get the 429: run its job again.
- The first run of a pull request with new Gradle files downloads them all.
- A new job that builds with Gradle follows the same rule: a release reads no
  cache.
