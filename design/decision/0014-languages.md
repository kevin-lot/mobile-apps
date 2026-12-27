# 0014. The languages of the apps, with French
- Date: 2026-12-27
- Status: accepted

## Context
This decision replaces decision 0013, which put the texts in files and hid French
until its translation. The texts of the two apps are now in French.

The user wants the apps in French and in English, in the language of the phone,
or in the one chosen in the settings.

## Decision

### The texts
- The texts of the screens are in `.arb` files, one for each language. The tool
  of Flutter, `gen-l10n`, makes the Dart code of them. Git keeps this code, as
  the one of `build_runner`.
- Each app has its texts, and `shared_ui` has the ones of its widgets.
- `intl` writes the days, the numbers and the plurals of each language.
- A text that Kotlin shows is a resource of Android.

### The choice of the language
- By default, the app is in the language of the phone. A phone in a language that
  the apps do not have gets English.
- Android keeps the choice of the user (`LocaleManager`), not the app. The
  settings of Android have the same choice for each app, so there is only one.
- `shared_language` has the list of the languages and the plugin that talks to
  Android. It completes the list of [decision 0011](0011-shared-packages.md). It
  uses no shared package, and `shared_ui` can use it.
- The settings of the two apps have the line "Language".

### The languages for Android
- `shared_language` has the list for Android (`app_languages.xml`). The manifest of
  each app names it (`localeConfig`): Gradle ignores this line in the manifest of
  a package.
- The bundle of Podkast has its Android texts in all the languages
  (`enableSplit = false`). If not, Google Play gives only the languages of the
  phone: a choice of French on a phone in English had an English notification.

## Other options
- The choice in the settings of the app, given to `MaterialApp`: the app and
  Android could each have a different choice.
- A list for Android in each app: two lists to keep the same.
- A package of the community for the texts: the tool of Flutter does the same,
  and its two packages were already there, with `material_ui`.
- The generated code out of git: the analyzer and the editor would need a build
  first.

## Consequences
- A new text needs its key in the two languages: see
  [development](../development.md), "Texts and languages".
- A language is in `AppLanguage` only when all its texts are translated, also the
  ones of Android: Android gives its resources by the language of the phone.
- A new language goes in `AppLanguage` and in `app_languages.xml`. A test fails
  when the two lists are different.
