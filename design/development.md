# Development

The repository has two Flutter apps, Podkast (`apps/podkast`) and Meteok
(`apps/meteok`), and the code that they share (`packages/`). It is
a pub workspace (`pubspec.yaml` at the root): each app and each package is a
member. Run the pub commands at the root:

```bash
flutter pub get
```

Regenerate the drift code of Podkast after a change of the database (or
`dart run build_runner build -d` in `apps/podkast`). The providers are written
by hand in the two apps:

```bash
dart run build_runner build -d --workspace
```

Make the code of the texts again after a change of an `.arb` file, in the
folder of the app or of `shared_ui`:

```bash
flutter gen-l10n
```

GitHub Actions checks the generated code (`build_runner` and `gen-l10n` must
change nothing), the analyzer, and the tests of each app and package, on each
pull request (`.github/workflows/ci.yml`). It also builds the bundle of each
app. A push to `main` starts the same CI, then the release
([releases.md](releases.md)). Locally, the same checks, at the root, one time
before a push:

```bash
mise run local:check
```

Hardening checks the format, the workflows, the shell scripts and the coding rules later, from its
own folder.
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

The `audit` job of the CI looks for the known advisories of the packages
in `pubspec.lock` each time the CI runs: a new advisory makes it red.
Locally:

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

A package of `packages/` keeps the code of the two apps for one subject
([decision 0011](decision/0011-shared-packages.md)). Code goes there when the
two apps need it, or when it is a component that names nothing of its app. An
app adds the package as a path dependency.

- `shared_app`: what the app is, its version and its flavor (`app_version.dart`,
  `app_flavor.dart`), and how its Riverpod providers work (`providers.dart`: no
  new try by itself, `follow` for a provider that reads a store, and
  `valueOrThrow` for a provider that reads a `Result`).
- `shared_http`: the HTTP client (`http_client.dart`). Each app chooses how long
  it waits, and if it tries again. `answerOf` gives the answer of a request, or
  why there is none.
- `shared_language`: the languages of the apps, and the choice of the user, that
  Android keeps (`app_language.dart`, and its Kotlin plugin;
  [decision 0014](decision/0014-languages.md)).
- `shared_result`: `Result` and `Failure` (`result.dart`), for each function that
  can fail. A test reads a result with `valueOf` or `failureOf`
  (`testing.dart`).
- `shared_storage`: what the apps keep on the phone, each with a version in
  memory for the tests: the settings (`settings.dart`), and the secrets of the
  user, encrypted (`secret_storage.dart`,
  [decision 0014](meteok/decision/0014-encrypted-keys.md)).
- `shared_testing`: the tools of the tests, in the `dev_dependencies` of an app
  ([decision 0012](decision/0012-package-for-the-tests.md)). They are in
  `lib/support/`, as the tools of one app are in its `test/support/`: a file of
  `test/` is a test, or it is in `support/`. `support/` never has a test: the
  test of a shared tool is directly in `test/`, as
  `real_time_tester_test.dart`. `waitUntil` and `waitFor` wait for a file or an
  image in real time (`real_time_tester.dart`), `phone` sets the size, the
  letters and the animations of the phone (`test_phone.dart`), `pumpFor`,
  `settle` and `scrollAndTap` draw the frames (`frames_tester.dart`),
  `testFolder` makes a folder that the end of the test deletes
  (`test_folder.dart`), `AppLogoTester` gives the tests of the logo of an app
  (`app_logo_tester.dart`), and `FakeLanguageChoice` keeps the language as
  Android does (`fake_language_choice.dart`). To show one screen alone, each
  app and `shared_ui` have their `screenAlone`, in
  `test/support/screen_alone.dart`.
- `shared_ui`: the design of the two apps, the same in each
  ([decision 0015](decision/0015-one-design-for-the-apps.md)): the theme,
  the sizes, the bar at the top, the settings with the sources and the page
  of the API keys (`key_page.dart`: each app keeps its keys), the card that
  asks for a permission or a key (`setup_card.dart`: at the top of the screen,
  under the bar of the title, with the other cards; for a key or a
  folder, it opens its page), the loader (a
  pull to refresh, and the wait of a screen with nothing to show yet), the logo
  (`logo_layers.dart`, and `logo.gradle.kts` for the launcher), the question
  before an action (`confirm.dart`), the short messages (`messages.dart`), the
  data that did not load (`content_message.dart`), the choice of the language
  (`language_tile.dart`), the search while the user types
  (`typed_search.dart`), the texts of these widgets (`texts.dart`), and the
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

### The search while the user types
The two apps search while the user types. `TypedSearch` (`typed_search.dart`)
has the rule, and the screen makes the request:

- The search starts after a pause in the typing: one request for a word.
- The key "Search" of the keyboard starts it at once.
- A text that is too short ends the search at once.
- The same text again starts no new search.

Each app gives its pause and its smallest number of letters.

## Texts and languages

The texts of the screens are not in the Dart code
([decision 0014](decision/0014-languages.md)).

- `lib/l10n/<name>_en.arb` has the English texts, `<name>_fr.arb` the French
  ones. A new text goes in the two files, with the same key.
- A screen reads a text with `context.texts`, and a shared widget with
  `context.sharedTexts`.
- One key is one full sentence, with its values in it: the order of the words
  is not the same in each language. Use `plural` for a number of things.
- A text for the log or for an error is not for the user: it stays in the code,
  in English.
- A text that Kotlin shows, as the notification of the downloads, is a resource
  of Android: `res/values/strings.xml`, and `res/values-fr` for French.
- The names of the podcasts and of the episodes are data, also "Local files" and
  "Untitled podcast" that the app writes: they stay in English.
- A test that shows a widget gives `meteokTextsDelegates`,
  `podkastTextsDelegates` or `sharedTextsDelegates` to its `MaterialApp`.
- A plural in French uses `one`, with the number in it, and not `=1`: 0 is
  singular too ("0 podcast"). A space before `:`, `?`, `!`, `%` and `»`, and
  after `«`, is a no-break space.
- A text in a narrow place is short in the two languages: look at it on a screen
  of 360 dp, the headlines of Meteok first.
- A new language goes in `AppLanguage` when all its texts are translated, also
  the ones of Android, and in `app_languages.xml` of `shared_language`.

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
