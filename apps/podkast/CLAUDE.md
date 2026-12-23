# Podkast: notes for Claude

The rules of the repository are in the `CLAUDE.md` of the root: read it
first. Commands: the README "Setup" of the root (tools, checks), the README
of this folder (install on the phone), and `design/podkast/development.md` of
the root (code generation, schema changes). Don't copy them here.

## Scope

- Android (the user's phone) is the only platform
  ([decision 0004](../../design/podkast/decision/0004-android-only.md)). The tests run
  on the computer, with fakes for the Android services.
- Prefer the best Android solution (for example the native Google Cast
  SDK).
- No HTTP server on the phone (for example to cast local files).
- The app comes from the internal test of Google Play
  ([decision 0010](../../design/decision/0010-playstore.md)). Ask before you
  plan for a public release or for other platforms.

## Design

The design, the features and the decisions: `design/podkast/` of the root,
listed in [design/INDEX.md](../../design/INDEX.md).
Read the file of a subject before you change it; update it with the code.

## Rules

- No secret in the app or the repository: the user enters the Podcast
  Index key in the settings (`PodcastIndexKeyStore`). The old
  `podcast_index.json` may still be on the computer: never print it, never
  commit it.
