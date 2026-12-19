<!-- The steps of the dependency agent
(.github/workflows/dependencies-github-agentic-workflow.md). The workflow adds its sections
"Branch" and "Result". gh aw puts this file before the text of the workflow. -->

Do the section "Branch" of this prompt first, then the steps below, then the section "Result".

Read CLAUDE.md and follow it, and the CLAUDE.md of each app in `apps/`. The repository
is a pub workspace: run each command at the root, where `pubspec.lock` is for all the apps.

Run each command alone, exactly as written: no `;`, `&&`, `|`, loop or redirection. Bash
refuses each command that is not in the list of allowed commands. If Bash refuses a command,
run its parts one at a time.

## Updates

1. Run `flutter pub upgrade`. If pubspec.lock changes, run
   `dart run build_runner build -d --workspace`,
   then `mise run local:check`. When it passes, commit with the message "build(deps): update the
   packages to their compatible versions".
2. Run `flutter pub outdated`. Each direct dependency or dev dependency whose "Latest" is
   above its "Resolvable" is a major update. Do them one at a time (packages of one family,
   like drift and drift_dev, or riverpod and riverpod_generator, together):
   - Change the version constraint in the pubspec.yaml of each app that uses the package
     (`apps/<app>/pubspec.yaml`), then run `flutter pub get`.
   - Read the changes of the package in its source under ~/.pub-cache/hosted (CHANGELOG.md,
     renamed items) and fix the code.
   - Run `dart run build_runner build -d --workspace` when the package generates code, then
     `mise run local:check` until it passes. Add a test when the behaviour can change.
   - Commit with the message "build(deps): <package> <version>" and a body that tells what
     changed in the code.
   - If you cannot make the check pass, undo this package (git checkout) and go on with the
     next one.
3. Run `mise run generated:hardening:audit`. For each advisory that has a fixed version, update the
   package to that version, as in step 2, and commit with the message "fix(deps): <package>
   <version> (<advisory ID>)". If it says that an accepted advisory does not apply anymore, remove
   it from osv-scanner.toml, and commit with the message "fix(deps): remove the accepted
   advisories that no longer apply". Do not add an accepted advisory to osv-scanner.toml. Do not
   change an `ignoreUntil` date.
4. If you made no commit, stop.
5. Write a text that lists each update, each package that you had to leave out, with the
   reason, and each advisory that has no fix. If the `ignoreUntil` date of an accepted advisory
   is past, start the text with the title "Advisories to review" and list them.

Never change the files under .github/, apps/podkast/drift_schemas/ or mise-tasks/, a mise.toml
file or podcast_index.json.
