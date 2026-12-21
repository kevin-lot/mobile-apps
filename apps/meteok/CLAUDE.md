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
- Five features for now: the rain of the next hour where the phone is
  (`design/meteok/feature/rain-next-hour.md`), the map of the rain around
  it (`design/meteok/feature/rain-map.md`), the rain of the next
  48 hours (`design/meteok/feature/rain-next-48-hours.md`), the
  temperature of the same three periods
  (`design/meteok/feature/temperature.md`), and the saved places
  (`design/meteok/feature/saved-places.md`). Ask before
  you plan another one (`design/meteok/roadmap.md`).
- The user enters the keys of Rainbow and of the API portal of Météo-France
  in the settings
  ([decision 0008](../../design/meteok/decision/0008-rain-from-rainbow.md)):
  never write them in a file of git, a build, a log or an error.

## Design

The design, the features and the decisions: `design/meteok/` of the root,
listed in [design/INDEX.md](../../design/INDEX.md).
Read the file of a subject before you change it; update it with the code.
