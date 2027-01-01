# Mobile apps: notes for Claude

A pub workspace with two Flutter apps for Android: Podkast
(`apps/podkast`) and Meteok (`apps/meteok`). Each app has its own
`CLAUDE.md`: read it before you change the app. The design and the docs
of all the apps are in `design/` and `doc/`, one subfolder for each app.

Commands live in two places, the one reference for each: `doc/install.md`
(tools, build, install on the phone) and the development file of
`design/` (checks, dependencies). Don't copy them here.

@README.md

## Design

The design of the repository and of each app, with their decisions:
[design/INDEX.md](design/INDEX.md).

## Rules

- Android (the user's phone) is the only platform of the two apps.
- Run `flutter pub get` at the root: one `pubspec.lock` for all the apps.
- To upgrade Flutter, change `mise.toml`, then run
  `mise lock --platform linux-x64`.
- The tasks of one app (`local:deploy-apk`, `local:run-*`) run in its folder
  (`cd apps/podkast`). Build an APK with `mise run local:deploy-apk`, or the
  two bundles with `mise run local:package` at the root: on a computer, the
  version is `0.0.0+<commit>`. `local:deploy-apk` also installs the APK on the
  phone when one is ready: run it only when the user asks for an install.
- A computer builds the dev app (Podkast Dev, Meteok Dev), beside the
  official one on the phone. Never install the flavor `prod`
  ([decision 0005](design/decision/0005-dev-and-official-apps.md)).
- Never run `flutter run` or `flutter install` directly: a lower build
  number makes flutter uninstall the app, and its data is lost. Use
  `mise run local:deploy-apk` or `mise run local:run-profile`.
- Each merge to `main` is a release of the two apps (`design/releases.md`):
  the title of the pull request gives the version. Never push a tag. Push and
  merge only when the user asks.
- Code for two apps goes in the package of its subject, in `packages/`. A
  component that names nothing of its app can go there before the second app
  needs it ([decision 0011](design/decision/0011-shared-packages.md)).
- The apps have one design: the same tooltips, bars, margins and settings.
  Their values are in `packages/shared_ui`, not in an app
  ([decision 0015](design/decision/0015-one-design-for-the-apps.md)).

## Memory

@.memory/MEMORY.md

## Conventions

- While you code, run only the tests of the code that changes. Run
  `mise run local:check` one time, before the push.
- No `else` at all: also not in an `if` that gives a value. Use a guard
  clause, a conditional expression or a `switch`. Comments say "or" or "if
  not". Generated code is excluded.
- UI text in simple English.
