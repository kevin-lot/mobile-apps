# Architecture of Meteok

Meteok is the weather app (`apps/meteok`): the rain where the phone is, or
at a saved place.

```
lib/
  main.dart            Entry point: reads the stored keys, places and shader, then shows the app
  src/api_key.dart     The keys of the sources, entered in the settings
  src/key_source.dart  The sources that ask for a key: Rainbow and the portal
  src/place.dart       The place: from the location service
  src/place_name.dart  The name of the town of a place, and the search of a town
  src/saved_places.dart  The saved places, and the one that the user chose
  src/slow_loading.dart  The setting "Slow loading"
  src/sun.dart         Day or night at a place, from a formula
  src/providers.dart   Riverpod providers: the state that the screens watch
  src/rain/            The forecasts and their clients, with no widget
  src/temperature/     The temperatures of AROME: their client and the GRIB2 reader
  src/ui/              The screen, its graph, its map, its words, the settings
shaders/               The colors of the rain, from the two sources
../../packages/        The code of the two apps: the settings, the secrets, the HTTP client, the design
test/                  Same layout as lib/src
```

Each map of the app is a `PlaceMap` (`src/ui/place_map.dart`): the base
map, the place in the middle, the zoom, and the move to a new place. The rain
and the temperature give only their layers, and tell when they are `ready`.
The steps of a map are the `MapFrames` (`src/ui/map_frames.dart`): the loop,
its lines and its time, the same for the rain and the temperature.
Until then, and until the style of the base loads, `MapSkeleton` (a light
wave, `src/ui/view_skeleton.dart`) covers the map: the base and the layers show
together. Under each map, a `ColorScale` (`src/ui/color_scale.dart`) gives
the values of its colors; `colorAt` gives the same colors to the graphs.

Each view, rain or temperature, has the same top, `ViewTop`
(`src/ui/rain_parts.dart`): the place line, the `Headline`, then the graph.
A graph has its `GraphHours` (`src/rain/graph_hours.dart`): its start, its end,
the times under it, and the place of a time on its width.
While the first data load, `ViewSkeleton` (`src/ui/view_skeleton.dart`) has
the same parts, with a gray graph that moves. The page, `_Fitted`
(`src/ui/rain_screen.dart`), shows the map from the first top only. So the
maps are at the same place in each view, before and after the data.

The six views are the pages of one row, each a `_ViewPage`
(`src/ui/rain_screen.dart`). A page reads its data only while it is on the
screen, and keeps its map. It shows its loaders by one rule
([loaders](feature/rain-next-hour.md#loaders)); `HandRefresh`
(`src/ui/place_map.dart`) tells the map that the user asked for a refresh.

Each loading animation shows through a `LongWait`
(`src/ui/long_wait.dart`): with the setting "Slow loading", it stays at least
4 seconds. A new loading animation goes through it too.

The place of the forecasts is `placeProvider`: the saved place that the user
chose (`shownPlaceProvider`), or the place of the phone
(`devicePlaceProvider`). A saved place never asks the phone. The menu of the
places is `choosePlace` (`src/ui/place_menu.dart`)
([saved places](feature/saved-places.md)).

Riverpod's automatic retry is off: a retry would show the question of the
location permission again. A failure shows a button "Try again".

## Platform

- Android 15 and later is the only platform: `minSdk` is 35
  ([decision 0013](decision/0013-android-only.md)). Do not add a check of the
  platform.
- Test the problems of location on the phone, or in the widget tests.

## Data

The sources, with one client each
([decision 0008](decision/0008-rain-from-rainbow.md)):

| Source | Client | Gives |
|---|---|---|
| Rainbow | `rainbow_client.dart` | The forecasts for a point, and the map of Now |
| API portal of Météo-France, model AROME | `arome.dart` | The rain maps of +24 h and +48 h |
| API portal of Météo-France, AROME and AROME-PI (WCS) | `temperature_client.dart` | The temperature of the next hour, and the temperature maps ([decision 0015](decision/0015-temperature-from-rainbow-and-arome.md)) |
| Géoplateforme of IGN | `base_map.dart` | The base map, in vector tiles ([decision 0011](decision/0011-plan-ign-vector-in-gray.md)) |
| geo.api.gouv.fr | `place_name.dart` | The name of the town, and the towns of a name |

- Only its client knows the address and the format of a source. The screens
  use the models of the app (`RainForecast`, `HourlyForecast`): another source
  means a new client, and the models stay.
- A client of a source gets its HTTP client from `sourceClient`
  (`src/rain/source_failure.dart`): new tries after a closed connection, and the
  whole answer in 20 seconds. The names of the towns use `wholeAnswers`: the
  same wait, with no new try. The tiles stop after 20 seconds of silence.
- A client of a source with a key asks with `bodyWithKey`, in the same file. A
  401 or a 403 is then `KeyRefused`, with its `KeySource`. Without a key, the
  failure is `NoKey`.
- Rainbow publishes its format as an OpenAPI file, from its docs
  (doc.rainbow.ai).
- `snapshotProvider` is the time of the last data of Rainbow. The graph and
  the tiles of Now follow it: each reading asks for it again.
- Each layer of the map loads its images, and keeps them in the disk cache of
  flutter_map
  ([decision 0009](decision/0009-rain-in-the-layers-of-flutter-map.md)).
- The keys of Rainbow and of the portal are personal: the user enters them,
  and they stay on the device, encrypted with a key of the Android Keystore
  ([decision 0014](decision/0014-encrypted-keys.md)).
- The keys go in a header, never in an address. They are never in a log, in
  an error, in the repository or in a build.
- Android makes no backup of the app (`allowBackup` is false): the keys stay
  on the device.
