# 0001. One repository for the apps, as a pub workspace
- Date: 2026-12-10
- Status: accepted. [0003](0003-release-for-each-commit.md) replaces its tags for each app.

## Context
The repository had one app, Podkast, at its root. A second Flutter app,
Meteok, comes next. The two apps use the same tools: Flutter, mise,
Hardening, the CI and the dependency agent. Two repositories would keep two
copies of these tools, and their versions would drift apart.

## Decision

### Layout
- Each app is a folder of `apps/`: `apps/podkast`, `apps/meteok`.
- The root keeps the tools of all the apps: `mise.toml`, `mise-tasks/`,
  `tools/hardening`, `.github/`, the analysis options.
- Podkast moved with `git mv`, so `git log --follow` keeps its history.
  The move kept the content of the files: the drift schemas and the
  generated code stay the same. Only `pubspec.yaml` (`resolution:
  workspace`), one comment of `build.gradle.kts` and the ignore list of
  `android/` changed.

### Packages
- A pub workspace: the `pubspec.yaml` of the root lists the apps, and each
  app has `resolution: workspace`. One `pubspec.lock` for all the apps.
- No shared package now. Code goes to a package of `packages/` only when a
  second app needs it.

### Tasks
- mise runs the tasks. `mise run check` checks all the apps.
- The build tasks (`local:*`) run in the folder of an app. Its `mise.toml`
  gives the name, the Android package and the prefix of its tags.
- The tags of each app have its name as prefix: `podkast-v*` and
  `meteok-v*`. The tag `podkast-v1.7.1` is on the commit of the last
  release `v1.7.1`, so the build numbers of Podkast keep growing.

### Platform
- Meteok follows Podkast: Android only, Android 15 and later, the same
  stack (Riverpod, material_ui).

## Other options
- Two repositories: two copies of the tools and of the CI, and no simple
  way to share code later.
- Melos: it runs scripts in each package and versions the packages from the
  commits. mise already runs the tasks, and the versions come from git tags,
  not from `pubspec.yaml`. Melos is useful with many packages, or packages
  on pub.dev.
- Podkast keeps the tags `v*`: two forms of tags, and `v1.2.3` does not
  tell which app it is.
- A shared package now: it is not clear yet what Meteok needs.

## Consequences
- Run `flutter pub get` at the root.
- Run the build tasks in the folder of an app: `cd apps/podkast`.
- A new app: a folder of `apps/`, a line in the `workspace` of the root
  `pubspec.yaml`, and its `mise.toml` with `APP_NAME`, `APP_PACKAGE` and
  `APP_TAG_PREFIX`.
- The commits of all the apps count in the build number of each app.
- The CI checks all the apps in one job. If it gets slow, split it with
  `paths:` filters.
