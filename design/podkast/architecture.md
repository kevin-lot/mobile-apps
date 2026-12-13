# Architecture

Three layers. Only the last one knows Flutter widgets.

- **Data and playback** (`data/`, `db/`, `library/`, `local/`, `playback/`,
  `cast/`, `ratings/`): plain Dart. Stores tell their changes with
  `ChangeNotifier` or `ValueListenable`.
- **Providers** (`lib/src/providers/`, Riverpod 3 with code generation):
  - `services.dart`: one provider per service. `main` creates them; tests
    replace them with fakes.
  - `feeds.dart`: what pages show, live from the database.
  - `state.dart`: the player's and stores' state as values. A widget
    rebuilds only when its value changes.
- **UI** (`lib/src/ui/`): widgets that watch providers and call services.

Riverpod's automatic retry is off: a failure shows a Retry button.

```
lib/
  main.dart            Entry point, creates the services
  src/models/          Podcast, Episode, PodcastEpisode
  src/data/            Podcast Index, Apple search, RSS, episode identity
  src/db/              SQLite schema, migrations, migration data imports
  src/library/         Feeds, subscriptions, downloads, OPML, backup, settings
  src/local/           The podcasts folder: scan, tags, MP3 durations
  src/playback/        Player, queue, progress, sleep timer, speed and boost
  src/cast/            Google Cast
  src/ratings/         Apple ratings
  src/providers/       Riverpod providers
  src/ui/              Screens; player/ and podcast/ for their parts
drift_schemas/         The schema at every version
test/                  Same layout as lib/src; app/ tests the whole app
```

## How data is kept

All data is in SQLite (drift), in `podkast.sqlite` in the app's data folder.

- **Feeds** are rows: `podcasts` and `episodes`. A page shows them at once.
  A feed is read again when its page opens (if older than 1 hour), on a
  pull, and at start for subscriptions older than 6 hours. Requests send
  `ETag` / `Last-Modified`: an unchanged feed costs a 304.
- **An episode's key** is `feedUrl#id`. The id is the feed's `<guid>`, or
  if it has none, `h1:` + a SHA-1 of the audio URL and the date. Progress,
  downloads and the queue use this key.
- **Merging a feed**: new episodes are added, others updated. An episode gone
  from the feed is kept while it is in use (progress, download, queue,
  player); if not, deleted.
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
`shared_preferences` choices. Secrets stay out. A restore copies the file
to the support folder. The next start puts it in place of the database,
before anything opens it. Drift then upgrades an older schema. The
decision: [0001](decision/0001-backup.md).
