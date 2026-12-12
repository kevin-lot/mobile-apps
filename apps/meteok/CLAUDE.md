# Meteok: notes for Claude

The rules of the repository are in the `CLAUDE.md` of the root: read it
first. Commands: the README "Setup" of the root (tools, checks) and the
README of this folder (install on the phone). Don't copy them here.

## Scope

- Android (the user's phone) is the platform, Android 15 and later, as
  Podkast ([decision 0001](../../design/decision/0001-monorepo.md)). Linux
  is for tests only, with no release
  ([decision 0002](../../design/meteok/decision/0002-linux-for-tests.md)):
  the code must work on both.
- Three features for now: the rain of the next hour where the phone is
  (`design/meteok/feature/rain-next-hour.md`), the map of the rain around
  it (`design/meteok/feature/rain-map.md`), and the rain of the next
  48 hours (`design/meteok/feature/rain-next-48-hours.md`). Ask before
  you plan another one (`design/meteok/roadmap.md`).
- The token of the Météo-France app is public, in the code. The user
  enters the key of the API portal in the settings
  ([decision 0003](../../design/meteok/decision/0003-token-in-the-code.md)):
  never write this key in a file of git, a build, a log or an error.

## Design

The design, the features and the decisions: `design/meteok/` of the root,
listed in [design/DESIGN.md](../../design/DESIGN.md).
Read the file of a subject before you change it; update it with the code.

## Rules

- Releases: a tag `meteok-v<version>`, then `mise run local:create-release`
  in this folder (`design/releases.md` of the root). Tag, push and release
  only when the user asks.
