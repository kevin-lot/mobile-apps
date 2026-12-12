# Design

How the repository and its apps are built, why, and what comes next. For
the developers and the agents. Read the file of a subject before you change
it, and update it with the code.

## Repository

- [Development](development.md): the workspace, code generation, checks,
  dependencies.
- [Releases](releases.md): versions from git tags, build numbers, releases,
  for each app.

### Decisions

- [0001. One repository for the apps, as a pub workspace](decision/0001-monorepo.md)
- [0002. One design for the apps](decision/0002-one-design-for-the-apps.md)

## Podkast

The podcast app (`apps/podkast`).

- [Architecture](podkast/architecture.md): the layers, the folders, and how
  data is kept.
- [Database schema history](podkast/database-schema.md): what each version
  of the schema added.
- [Development](podkast/development.md): code generation, schema changes.
- [Notifications](podkast/notifications.md): the Android notification
  channels, their importance, and why.
- [Roadmap](podkast/roadmap.md): what comes next.

### Features

One behaviour in each file, with its rules and examples.

- [Cast](podkast/feature/cast.md)
- [Chapters](podkast/feature/chapters.md)
- [Device folder](podkast/feature/device-folder.md)
- [Downloads in the background](podkast/feature/background-downloads.md)
- [Feeds](podkast/feature/feeds.md)
- [Full player opening](podkast/feature/full-player-opening.md)
- [MP3 duration](podkast/feature/mp3-duration.md)
- [Playback service](podkast/feature/playback-service.md)
- [Save a podcast to the device](podkast/feature/save-to-device.md)
- [Search](podkast/feature/search.md)

### Decisions

Podkast has its own numbers.

- [0001. A backup is one SQLite file, restored at the next start](podkast/decision/0001-backup.md)
- [0002. Show the chapters of an episode, from the best of three sources](podkast/decision/0002-chapters.md)
- [0003. Search for a show by the address of its feed](podkast/decision/0003-search-by-feed-address.md) (rejected)
- [0004. Android is the only platform](podkast/decision/0004-android-only.md)
- [0005. Android 15 is the minimum version](podkast/decision/0005-android-15-minimum.md)

## Meteok

The weather app (`apps/meteok`).

- [Roadmap](meteok/roadmap.md): what comes next.

### Features

- [Rain in the next hour](meteok/feature/rain-next-hour.md)
- [Rain maps](meteok/feature/rain-map.md)
- [Rain in the next 48 hours](meteok/feature/rain-next-48-hours.md)

### Decisions

Meteok has its own numbers.

- [0001. The rain of the next hour comes from the API of the Météo-France app](meteok/decision/0001-rain-from-the-meteo-france-app.md)
- [0002. Linux is a second platform, for tests](meteok/decision/0002-linux-for-tests.md)
- [0003. The token is in the code, the key of the map in the settings](meteok/decision/0003-token-in-the-code.md)
- [0004. The rain map shows AROME-PI on OpenStreetMap](meteok/decision/0004-rain-map-from-arome-pi.md)
- [0005. The base of the rain map is Plan IGN](meteok/decision/0005-plan-ign-for-the-map.md)
- [0006. The rain of today and tomorrow comes from Météo-France](meteok/decision/0006-days-from-meteo-france.md)
- [0007. The maps of the next 48 hours come from AROME](meteok/decision/0007-maps-of-the-days-from-arome.md)
