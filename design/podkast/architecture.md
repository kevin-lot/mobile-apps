# Architecture of Podkast

Podkast is the podcast app (`apps/podkast`). It has three layers. Only the last one knows
Flutter widgets.

- **Data and playback** (`data/`, `db/`, `library/`, `local/`, `playback/`,
  `cast/`, `ratings/`): no widget, and nothing of the life
  cycle of the app. Stores tell their changes with `ChangeNotifier` or
  `ValueListenable`.
- **Providers** (`lib/src/providers/`, Riverpod 3, written by hand as in
  Meteok):
  - `services.dart`: one provider per service. `main` creates them; tests
    replace them with fakes.
  - `feeds.dart`: what pages show, live from the database.
  - `state.dart`: the player's and stores' state as values. A widget
    rebuilds only when its value changes.
- **UI** (`lib/src/ui/`): widgets that watch providers and call services.

`lib/src/app_lifecycle.dart` follows the app for the services. When the user
leaves, it saves the progress. On the return, it refreshes the old feeds and scans
the folder. A widget can follow the app for its own animation
(`EntranceStagger`).

A function that can fail returns a `Result`, with a failure of its module:
`SourceFailure` for a server, `FolderFailure` for the podcasts folder. The
screen chooses the text for the user
([decision 0011](../decision/0011-shared-packages.md)).

Riverpod's automatic retry is off: a failure shows a Retry button.

```
lib/
  main.dart            Entry point, creates the services
  src/app_lifecycle.dart  What the app does on leave and on return
  src/models/          Podcast, Episode, PodcastEpisode, Chapter
  src/data/            Podcast Index, Apple search, RSS, episode identity
  src/db/              SQLite schema, migrations, migration data imports
  src/library/         Feeds, subscriptions, downloads, OPML, backup
  src/local/           The podcasts folder: scan, tags, MP3 durations
  src/playback/        Player, queue, progress, sleep timer, speed and boost
  src/cast/            Google Cast
  src/ratings/         Apple ratings
  src/providers/       Riverpod providers
  src/ui/              Screens; player/ and podcast/ for their parts
../../packages/        The code of the two apps: the settings, the secrets, the HTTP client, the results, the design
drift_schemas/         The schema at every version
test/                  Same layout as lib/src; app/ tests the whole app
```

## Platform

- Android 15 and later is the only platform: `minSdk` is 35
  ([decision 0004](decision/0004-android-only.md),
  [decision 0005](decision/0005-android-15-minimum.md)).
- A feature needs no version and no check for another platform, and no
  fallback. The code reads Android paths directly.
- New code does not check the Android version for 15 or earlier. The docs do
  not tell how an older version works.
- The tests run on the computer, with fakes of the Android services
  (`NoCaster`, `NoDownloadKeepAlive`, `NoLoudnessBoost`). A fake is for the
  tests only.
- To try the app by hand, use the phone: `mise run local:deploy-apk` or
  `mise run local:run-profile` in `apps/podkast`.

## How data is kept

All data is in SQLite (drift), in `podkast.sqlite` in the app's data folder.

- **Feeds** are rows: `podcasts` and `episodes`. A page shows them at once.
  A feed is read again when its page opens (if older than 1 hour), on a
  pull, and at start and on each return to the app for subscriptions older
  than 6 hours. Requests send
  `ETag` / `Last-Modified`: an unchanged feed costs a 304.
- **One refresh for all the podcasts**: `StoredSource` is the way to refresh,
  online or on the device. Pages read the database, and a source is read again
  when its date (`podcasts.fetched_at`) is too old. `MaxAge` has all the ages.
  Only the read of the source is different: the feed, or the folder.
- **Artworks**: one copy for each, with the same rule: see
  [Artworks](feature/artworks.md).
- **An episode's key** is `feedUrl#id`. The id is the feed's `<guid>`, or
  if it has none, `h1:` + a SHA-1 of the audio URL and the date. Progress,
  downloads and the queue use this key.
- **Merging a feed**: [Feeds](feature/feeds.md) gives the rules, also for the
  episodes gone from the feed.
- **Subscriptions, the queue, the player's episode and downloads** point at
  `podcasts` and `episodes` rows, so they show the feed's current title and
  artwork. These rows stay while they are pointed at, even after
  unsubscribing or choosing another folder.
- Feeds nobody subscribes to are deleted at the next start, except rows in
  use.
- `podcasts.seen_at` is when a podcast's page was last open: episodes
  first seen after it are new.
- `shared_preferences` keeps small choices: the folder, "Hide played", the
  speed and boost of each podcast.

## Backup and restore

The backup is one SQLite file: a copy of `podkast.sqlite` made with
`VACUUM INTO`, and a table `podkast_backup` for the format and the
`shared_preferences` choices. A restore copies the file
to the support folder. The next start puts it in place of the database,
before anything opens it. Drift then upgrades an older schema. If this
fails, the app keeps its current data. The decision:
[0001](decision/0001-backup.md).

- A change of the schema needs no change of the backup.
- A change of the file that an older app cannot read increases
  `backupFormat`.
- Secrets stay out of the backup: never put one in `shared_preferences`. The
  Podcast Index key is in the encrypted storage (`PodcastIndexKeyStore`).
- Android backs nothing up (`allowBackup`, `data_extraction_rules.xml`): a
  restore of Android cannot read the encrypted key.
- The audio files stay out too. A restore deletes none: they are in the
  podcasts folder, and the scan finds them again
  ([decision 0009](decision/0009-downloads-in-the-folder.md)).
