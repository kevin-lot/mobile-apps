# 0013. The languages of the apps
- Date: 2026-12-27
- Status: accepted

## Context
All the texts were in the Dart code, in English. The user wants the apps in
French too, in the language of the phone, or in the one chosen in the settings.

## Decision

### The texts
- The texts of the screens are in `.arb` files, one for each language. The tool
  of Flutter, `gen-l10n`, makes the Dart code of them. Git keeps this code, as
  the one of `build_runner`.
- Each app has its texts, and `shared_ui` has the ones of its widgets.
- `intl` writes the days, the numbers and the plurals of each language.

### The choice of the language
- By default, the app is in the language of the phone. A phone in a language that
  the apps do not have gets English.
- Android keeps the choice of the user (`LocaleManager`), not the app. The
  settings of Android have the same choice for each app, so there is only one.
- A new package, `shared_language`, has the list of the languages and the plugin
  that talks to Android. It completes the list of
  [decision 0011](0011-shared-packages.md). It uses no shared package, and
  `shared_ui` can use it.

### French comes later
- The French files have the English texts for now. `AppLanguage.offered` has only
  English: if not, a phone in French would show French dates in English
  sentences.
- With one language, the settings have no line "Language".

## Other options
- The choice in the settings of the app, given to `MaterialApp`: the app and
  Android could each have a different choice.
- A package of the community for the texts: the tool of Flutter does the same,
  and its two packages were already there, with `material_ui`.
- The generated code out of git: the analyzer and the editor would need a build
  first.

## Consequences
- A new text needs its key in the two languages: see
  [development](../development.md), "Texts and languages".
- When French is offered, tell it to Android too (`localeConfig` in the manifest
  of each app): its own settings then list the languages of the app.
