# Development

The repository has two Flutter apps, Podkast (`apps/podkast`) and Meteok
(`apps/meteok`), and the code that they share (`packages/`). It is
a pub workspace (`pubspec.yaml` at the root): each app and each package is a
member. Run the pub commands at the root:

```bash
flutter pub get
```

Regenerate the drift and Riverpod code of all the apps after a change of a
database or a provider (or `dart run build_runner build -d` in the folder
of one app):

```bash
dart run build_runner build -d --workspace
```

GitHub Actions checks the generated code of each app (`build_runner` must
change nothing), the format, the analyzer, and the tests of each app and
package, on each pull request (`.github/workflows/ci.yml`). It also builds the
APK of each app. A push to `main` starts the same CI, then the release
([releases.md](releases.md)). Locally, the same checks, at the root:

```bash
mise run local:check
```

Hardening checks the workflows, the shell scripts and the coding rules later, from its own folder.
The CI of a pull request does not check them.

After the tests of an app, the check runs its
`test/support/failing_app.dart` alone, when the app has one. This test fails
on purpose: the run must end, and not hang until the timeout.

The analysis options of the root apply to each app.

After a change of the tools in `mise.toml`, lock them again:

```bash
mise lock --platform linux-x64
```

## Dependencies

The workflow
`.github/workflows/dependencies-github-agentic-workflow.md` (GitHub Agentic
Workflows) updates the Dart and Flutter packages with Claude (Sonnet 5.5,
low effort). It runs `flutter pub upgrade`, then each major version one by
one, with `mise run local:check` after each. It adds its commits to its open
pull request (branch `deps/github-agentic-workflow`), or opens one; nothing
when all is up to date. Its pull requests do not start the CI: start the CI by
hand on the pull request, then read it like any other. Flutter itself is
not updated: change it in `mise.toml`.

The agent job cannot push: the code of the new package versions
(`build_runner`, the tests) runs without write access. A separate job pushes
the branch and opens the pull request.

It runs each Monday. To start it by hand: *Actions → Update the
Dart and Flutter packages → Run workflow*. After a change to the `.md` file,
compile it with the `gh aw` extension, and commit the two files:

```bash
gh extension install github/gh-aw
```

```bash
gh aw compile dependencies-github-agentic-workflow
```

Do not edit `dependencies-github-agentic-workflow.lock.yml`: `gh aw compile`
writes it.

The steps of the agent are in `.github/prompts/dependencies.md`. The workflow
reads this file when it runs: a change to the steps needs no compile. The
workflow adds its sections "Branch" (the branch of the pull request) and
"Result" (the pull request).

The `audit` job of the CI looks for the known advisories of the packages
in `pubspec.lock` each time the CI runs: a new advisory makes it red. The
dependency agent runs it too, when it runs, and updates the packages that
have a fixed version. Locally:

```bash
mise run generated:hardening:audit
```

When an advisory has no fix, or does not touch the apps, accept it in
`osv-scanner.toml`, with the reason:

```toml
[[IgnoredVulns]]
id = "GHSA-xxxx-xxxx-xxxx"
reason = "<package>, no fixed version. <Why it does not touch the apps.>"
```

## Shared packages

A package of `packages/` keeps the code that two apps use. Code goes there
only when the second app needs it
([decision 0001](decision/0001-monorepo.md)). An app adds the package as a
path dependency.

- `shared_ui`: the design of the two apps, the same in each
  ([decision 0002](decision/0002-one-design-for-the-apps.md)): the theme,
  the sizes, the bar at the top, the settings with the sources and the form
  of the API keys (`key_form.dart`: each app keeps its keys), the card that
  asks for a permission or a key (`setup_card.dart`: at the top of the screen,
  under the bar of the title, with the other cards; for a key or a folder, it
  opens the settings, and the line to set blinks, with no form), the loader (a
  pull to refresh, and the wait of a screen with nothing to show yet), the logo
  (`logo_layers.dart`, and `logo.gradle.kts` for the launcher), and the
  system setting that removes the animations (`motion.dart`).

The rules of the common design:

- Only the logo, the seed of the colors and the content are different in the
  two apps.
- A common value (height, margin, position, shape) has one place:
  `shared_ui`. An app does not write its own.
- A widget that the two apps show goes to `shared_ui`, with its test.
- A tooltip is at the place that the theme gives, above the finger.
  `NavigationDestination` puts its own at a fixed place: turn it off, and put
  a `Tooltip` around it, as Meteok does.
- A change of `shared_ui` changes the two apps: look at both.

## A new app

1. Make its folder in `apps/`, with `resolution: workspace` in its
   `pubspec.yaml`.
2. Add the folder to the `workspace` of the root `pubspec.yaml`.
3. Write its `mise.toml`, with `APP_DIR`, `APP_NAME` and `APP_PACKAGE`: the
   build tasks need them. `mise run local:package` finds each app of `apps/`.
4. Write its flavors `dev` and `prod` in `android/app/build.gradle.kts`, and
   `default-flavor: dev` in its `pubspec.yaml`
   ([decision 0005](decision/0005-dev-and-official-apps.md)).
5. Draw its icon in `assets/icon/`: `background.svg` and `foreground.svg`. Apply
   `logo.gradle.kts` in its `build.gradle.kts`, as the other apps do.

## Design docs

- The docs of the repository are at the root of `design/`. Each app has its
  folder: `design/podkast/`, `design/meteok/`.
- Read the doc of a subject before you change it, and update it with the code.
- A file of `feature/` tells one behaviour, with its rules and examples.
- A file of `decision/` tells why. The repository and each app have their own
  numbers.
