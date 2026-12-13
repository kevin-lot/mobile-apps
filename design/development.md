# Development

The repository is a pub workspace (`pubspec.yaml` at the root): each app of
`apps/` and each package of `packages/` is a member. Run the pub commands at
the root:

```bash
flutter pub get
```

Regenerate the drift and Riverpod code of all the apps after a change of a
database or a provider (or `dart run build_runner build -d` in the folder
of one app):

```bash
dart run build_runner build -d --workspace
```

GitHub Actions checks the workflows (actionlint), the shell scripts
(shellcheck, shfmt), the generated code of each app (`build_runner` must
change nothing), the format, the coding rules with the analyzer, and the
tests of each app and package on every push (`.github/workflows/ci.yml`).
Locally, the same checks, at the root:

```bash
mise run check
```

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
one, with `mise run check` after each. It adds its commits to its open pull
request (branch `deps/github-agentic-workflow`), or opens one; nothing when
all is up to date. Its pull requests do not start the CI: start the CI by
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
in `pubspec.lock` on every push: a new advisory makes the CI red. The
dependency agent runs it too, when it runs, and updates the packages that
have a fixed version. Locally:

```bash
mise run audit
```

When an advisory has no fix, or does not touch the apps, accept it in
`osv-scanner.toml`, with the reason:

```toml
[[IgnoredVulns]]
id = "GHSA-xxxx-xxxx-xxxx"
reason = "<package>, no fixed version. <Why it does not touch the apps.>"
```

## Shared packages

A package of `packages/` keeps the code that two apps use
([decision 0001](decision/0001-monorepo.md)). An app adds it as a path
dependency.

- `shared_ui`: the design of the two apps, the same in each
  ([decision 0002](decision/0002-one-design-for-the-apps.md)): the theme,
  the sizes, the bar at the top, the settings, the loader (a pull to
  refresh, and the wait of a screen with nothing to show yet), and the
  system setting that removes the animations (`motion.dart`).
