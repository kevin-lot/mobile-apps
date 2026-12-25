# Roadmap of the repository

The refactor by concept: one type for each concept, with its data and its
behaviour, and no copy of it. The order is the order of the work: first the
tools of the tests, then the most useful concepts. One pull request for each.
A refactor does not change what the user sees: the fix of a bug is apart.

The features to come are in the roadmap of each app:
[Podkast](podkast/roadmap.md), [Meteok](meteok/roadmap.md).

## Concepts

The paths start at `apps/podkast/` (P) or `apps/meteok/` (M).

| # | Concept | App | Status |
|---|---|---|---|
| 1 | [The episode in a test](#1-the-episode-in-a-test) | Podkast, tests | To do |
| 2 | [A wait in real time](#2-a-wait-in-real-time) | The two apps, tests | To do |
| 3 | [What plays now](#3-what-plays-now) | Podkast | To do |
| 4 | [The data of a map at one time](#4-the-data-of-a-map-at-one-time) | Meteok | To do |
| 5 | [The audio to fetch](#5-the-audio-to-fetch) | Podkast | To do |
| 6 | [A source with a key](#6-a-source-with-a-key) | Meteok | To do |
| 7 | [The hours of a graph](#7-the-hours-of-a-graph) | Meteok | To do |
| 8 | [A selection of rows](#8-a-selection-of-rows) | Podkast | To do |
| 9 | [A sheet of the player](#9-a-sheet-of-the-player) | Podkast | To do |
| 10 | [A message in place of the content](#10-a-message-in-place-of-the-content) | The two apps | To do |
| 11 | [One run at a time](#11-one-run-at-a-time) | Podkast | To do |

### 1. The episode in a test
- **What it has:** the title of an episode. It finds its row, plays it, opens its
  menu, reads its state, and opens the full player.
- **Copies:** the row is found by its `ListTile` in
  P `test/app/episode_actions_test.dart` and `podcast_page_test.dart`, and one
  time in `player_test.dart`. Three functions `openPlayer`: `cast_test.dart`,
  `chapters_test.dart`, `player_layout_test.dart`. The same tap on the title in
  52 places of 7 files.
- **Type:** a helper in P `test/support/`, that replaces `pickFromEpisodeMenu`.
- **Why first:** the concepts 3, 8 and 9 change these widgets. After it, the
  structure of a row is in one place of the tests.

### 2. A wait in real time
- **What it has:** a condition and a limit. It lets the files and the images
  load, frame by frame, and fails with a message at the limit.
- **Copies:** `settleIo` in P `test/app/backup_test.dart`,
  `subscriptions_transfer_test.dart` and `downloads_test.dart`;
  `loadInRealTime` in P `test/ui/artwork_test.dart`; a loop in
  M `test/ui/arome_layer_test.dart`. Today, they stop at the limit and tell
  nothing.
- **Type:** one function with its condition. To decide: its place for the two
  apps (there is no package for the tests).

### 3. What plays now
- **What it has:** the state (plays, loads, position, length) and the commands
  (play, pause, seek), on the phone or on the Cast speaker.
- **Copies:** the choice between the phone and the speaker is in
  P `lib/src/ui/player/controls.dart` (the commands and the button),
  `ui/player/seek_bar.dart`, and two times in `providers/state.dart` (the
  chapter, the played part). The limits of a seek are in `cast/caster.dart` and
  `playback/audio_handler.dart`.
- **Places that forget the speaker:** `ui/podcast/episode_tile.dart`,
  `ui/podcast_grid.dart`, `ui/player/player_screen.dart` (the artwork in pause),
  `ui/player/queue_screen.dart`: see [the bugs](#bugs-to-fix).
- **Type:** one object that the UI reads and commands. The queue and the volume
  stay in `CastSync`.

### 4. The data of a map at one time
- **What it has:** a layer, its time, and its state: it loads, it is ready, it
  failed.
- **Copies:** in M `lib/src/ui/`: `RainFrame` with a map of booleans and
  `_RainTiles` (`rain_map.dart`); `_ready` and `_failed` with their callbacks
  (`temperature_map.dart`); "out of the zone of AROME" in `arome_layer.dart` and
  `temperature_map.dart`.
- **Type:** the frame of a map, with its state. The rain has many frames, the
  temperature has one. The painters and the loaders stay apart.

### 5. The audio to fetch
- **What it has:** an episode and its part file. It gives the name of the file,
  gets the audio with a size limit, tells its progress, stops, and deletes the
  part.
- **Copies:** P `lib/src/library/downloads.dart` and
  `lib/src/playback/next_preloader.dart`, with the same rule for the name.
- **Type:** one transfer. The slots, the rows and the new tries stay in
  `DownloadManager`.

### 6. A source with a key
- **What it has:** the name of a source, its stored key, its form, its line in the
  settings, and the words for "no key" and "key refused".
- **Copies:** in M `lib/src/`: a pair for Rainbow and the portal in
  `api_key.dart`, `providers.dart`, `ui/key_forms.dart`,
  `ui/settings_screen.dart` and `ui/rain_screen.dart`. The test "401 or 403" is
  in 4 places: `rain/arome.dart`, `ui/rain_screen.dart`, and two times in
  `ui/rain_words.dart`.
- **Type:** the source, and a `SourceError` that knows if the key is refused. The
  portal has two rights, AROME and AROME-PI: the type must tell them apart.

### 7. The hours of a graph
- **What it has:** a start, an end and the times to write. It gives the place of
  a step on the width.
- **Copies:** in M `lib/src/`: `RainTimeline` (`ui/rain_screen.dart`) and
  `DayTimeline` (`ui/day_view.dart`) draw the same bars; the start and the end of
  a period are computed two times in `rain/hourly_forecast.dart`, and again in
  `ui/rain_screen.dart`; the times of each 6 hours are in `ui/day_view.dart` and
  `ui/rain_screen.dart`.
- **Type:** the hours of a graph, and one widget for the bars of the rain.

### 8. A selection of rows
- **What it has:** the selected keys. It starts, adds, removes, ends when it is
  empty, forgets the rows that left the list, and Back ends it.
- **Copies:** P `lib/src/ui/podcast/podcast_screen.dart` with
  `selection_bar.dart`, and `ui/storage_screen.dart`.
- **Type:** a value for the selection, and one bar that takes its actions. The
  range by a long press stays in the page of a podcast only.

### 9. A sheet of the player
- **What it has:** a screen that comes from the left or from the bottom, by
  `PlayerDock`, in the colors of the podcast.
- **Copies:** in P `lib/src/ui/`: `PlayerScreen.route` and `QueueScreen.route`;
  the same choice two times in `player/drag_to_open.dart`; the preview under the
  finger in `player/drag_to_open.dart` and `common.dart`.
- **Type:** the choice and the preview go with `PlayerDock`. The two routes stay
  apart ([full player opening](podkast/feature/full-player-opening.md)).

### 10. A message in place of the content
- **What it has:** a text, with an icon and one action if necessary.
- **Copies:** `LoadFailed` (`shared_ui`); `_Message` in
  P `lib/src/ui/discover_screen.dart`; `_Empty` in `library_screen.dart`; the
  empty lists of `latest_episodes_screen.dart`, `storage_screen.dart` and
  `podcast/podcast_screen.dart`; `_Message` in
  M `lib/src/ui/place_search_screen.dart`; `_Problem` in `ui/rain_screen.dart`.
- **Type:** `LoadFailed` becomes this widget. To decide: "Retry" or "Try again",
  and one style of the text. This is a visible change.

### 11. One run at a time
- **What it has:** the work that runs for a key. A second call joins it, and its
  end forgets it.
- **Copies:** in P `lib/src/`: `library/artworks.dart` (two times),
  `library/feed_repository.dart`, `playback/player_chapters.dart`,
  `local/podcast_folders.dart`; with no key in `library/feed_refresher.dart` and
  `local/local_library.dart`. Three of them have the same comment on the same
  trap.
- **Type:** a small class. `scanShow` stays apart: with `force`, it waits for the
  run and starts another one.

## What stays apart

- `EpisodeTile` and `EpisodeRow`: two roles, two taps
  ([design system](design-system.md)).
- The bars of the rain and the line of the temperature: a level for a step, and a
  value at a time ([temperature](meteok/feature/temperature.md)).
- The tiles of Rainbow and the images of AROME: two formats
  ([decision 0009](meteok/decision/0009-rain-in-the-layers-of-flutter-map.md)).
- The merge of an online feed and of a folder: two rules for an episode that is
  gone ([feeds](podkast/feature/feeds.md),
  [folder](podkast/feature/device-folder.md)).
- `ProgressRing` and `ProgressOutline`: one glides, the other does not.
- The waits and the new tries of HTTP in the two apps
  ([decision 0011](decision/0011-shared-packages.md)).
- The stored choices of Meteok: a key is written before it shows, a place shows
  before it is written.
- `isScheme('file')`: one line with no behaviour. `isOnDevice` has another
  meaning: it also accepts `content:`.
- The fake player and the fake audio platform of the tests: two levels of the
  player.

## Bugs to fix

Found in the code during the analysis (2026-12-24). **None is reproduced yet**:
the fix of each one starts with a test that fails. The fix is apart from the
refactor. "When" tells if it is simpler after a concept.

### Podkast

The paths start at `apps/podkast/lib/src/`.

| Bug | Where | When |
|---|---|---|
| **The listening position is lost.** The user casts from 5:00, pauses the speaker at 30:00, then leaves the app: 5:00 is saved, the position of the phone | `saveProgress` in `playback/progress_tracking.dart` | First |
| **The listening position is lost.** After a start of the app, ±10 s before play counts from 0:00, not from the saved position | `seekBy` in `playback/audio_handler.dart` | First |
| During a cast, a tap on an episode in a list, or on a row of the queue, plays on the phone too | `ui/podcast/episode_tile.dart`, `ui/player/queue_screen.dart`. To decide: what a tap on another episode does during a cast | After 3 |
| During a cast, the row, the grid and the artwork show a pause while the speaker plays | `ui/podcast/episode_tile.dart`, `ui/podcast_grid.dart`, `ui/player/player_screen.dart` | After 3 |
| A cast that ends from the speaker or another phone does not give its position to the player of the phone | `cast/google_caster.dart`: only the button of the app does it (`ui/player/cast_button.dart`) | After 3 |
| In Storage, a selected download that ends gets another key: the bar still tells "1 selected", with no row | `ui/storage_screen.dart` | After 8 |
| A cancelled download with a silent server keeps its slot until the next data, 30 seconds at most | `_fetch` in `library/downloads.dart`; the preloader stops at once | After 5 |
| The search can show a podcast two times, with `http` and `https`, when it has no Apple id | `data/typeahead_directory.dart` compares the full addresses, `data/merged_directory.dart` does not | At any time |
| One bad address in an answer of Podcast Index loses all its results | `Podcast.fromPodcastIndex` in `models/podcast.dart` | At any time |
| The cover for the folder has no size limit, and a web page can be saved as `cover.jpg` | `_saveCover` in `local/podcast_folders.dart`; the check is in `library/artwork_files.dart` | At any time |
| A pull on Trending can give the list of the last 10 minutes, and store it as new | `library/trending_store.dart` asks `data/cached_directory.dart` | At any time |

### Meteok

The paths start at `apps/meteok/lib/src/`.

| Bug | Where | When |
|---|---|---|
| After a change of place, if the forecast fails, the one of the old place shows under the new name. For the same place, it is the rule ([next hour](meteok/feature/rain-next-hour.md)) | `_top` in `ui/rain_screen.dart` | At any time |
| If a new grid of the temperature fails, the old one stays under the new time, or for the old place, with no message | `_TemperatureLayerState` in `ui/temperature_map.dart` | After 4 |
| After a change of place, the rain map of +24 h or +48 h can show with no rain before its new image: it looks like dry weather | `_images` in `ui/rain_map.dart` | After 4 |
