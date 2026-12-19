# 0003. Each commit of `main` is a release
- Date: 2026-12-13
- Status: accepted. [0004](0004-sign-in-the-ci.md) replaces the place of its signature.

## Context
A person made each release on a computer: choose the version, push the tag
of the app, then run `local:create-release`.

- A merged change did not come to the phone until this work was done.
- The release needed the computer that has the key.
- Each app had its own tags and its own releases: two times the same work.
- The other projects of the user release each commit of `main`, with the
  same tasks of Hardening.

## Decision

### The release
`.github/workflows/release.yml` runs on a push to `main`. Its jobs run in
this sequence:

1. `create-tag` runs `mise run generated:hardening:create-tag`: the version
   comes from the Conventional Commits since the last release tag.
2. `ci` runs the full CI on this commit, with the output `version` of
   `create-tag`. Its job `package` builds the APK of each app with
   `mise run local:package`, and this version in `RELEASE_VERSION`.
3. `sign-apk` runs `mise run local:sign-apk`. Only this job can read the
   release key, and it runs no code of the packages.
4. `create-release` runs `mise run generated:hardening:create-release` with
   the output `tag` of `create-tag`: one GitHub release, with the two APKs.

The workflow has a queue (`queue: max`): two close merges give two releases,
in their order. Without the key, the release stops at `sign-apk`, and nothing
is public.

### One version for the two apps
The tags are `v<version>`, for the two apps. This replaces the tags
`podkast-v*` and `meteok-v*` of
[decision 0001](0001-monorepo.md). The first tag is `v1.110.0`: the phone has
the build number 11001000 (Podkast 1.10.1), and the number must grow.

### The build number
`MAJOR·10⁷ + MINOR·10⁴ + PATCH·10² + BUILD`. `BUILD` is the number of the run
(`github.run_attempt`). A build with no release, in a pull request or on a
computer, has the version `0.0.0+<commit>` and the build number
2 100 000 000. See [releases.md](../releases.md).

### A pull request tests the release
The CI of a pull request builds the two APKs with the version
`0.0.0+<commit>`, then runs `local:sign-apk` with a key that it makes and
forgets. Only the version of `create-tag`, the real key and the publication
come after the merge. `mise-tasks/local/lib/version.test.sh` tests the
version and the build number of a release.

## Other options
- A version for each app: two tags and two releases for one commit, and a
  rule to find which app changed. The packages of `packages/` change the two.
- The old form of the build number (`PATCH·10³ + commits since the tag`):
  each commit now has a tag, so the count is always 0. A minor version above
  99 was not possible.
- A key in the job that builds: the plugins of Gradle and the packages could
  read it.
- A release only for `feat` and `fix`. The user wants one rule with no
  exception.

## Consequences
- Each merge is public some minutes later, also when it changes only the
  docs. The two apps get a new version, also when only one changed.
- `local:create-release` does not exist anymore. The README of each app
  tells how to install a build of a computer.
- After 99 patch versions with no `feat`, the build fails: the next `feat`
  starts a new minor version.
- The title of a pull request gives the version: use the type that the change
  has.
- Only `create-tag` looks for the last tag. The other jobs get the version or
  the tag from its outputs: two searches could give two versions.
- The tasks of the project are in `mise-tasks/local/`. The tasks in
  `mise-tasks/generated/` are copies that Hardening writes: change them in
  Hardening.
