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
- A Play Store release for a few people is not decided: ask before you
  plan for it or for other platforms.

## Design

The design, the features and the decisions: `design/podkast/` of the root,
listed in [design/INDEX.md](../../design/INDEX.md).
Read the file of a subject before you change it; update it with the code.

## Rules

- No secret in the app or the repository: the user enters the Podcast
  Index key in the settings (`PodcastIndexKeyStore`). The old
  `podcast_index.json` may still be on the computer: never print it, never
  commit it.
- Releases: a tag `podkast-v<version>` (minor for features, patch for
  fixes), then `mise run local:create-release` in this folder
  (`design/releases.md` of the root). Tag, push and release only when the user asks.
