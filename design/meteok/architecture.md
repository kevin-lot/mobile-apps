# Architecture of Meteok

Meteok is the weather app (`apps/meteok`): the rain where the phone is, or
at a saved place.

```
lib/
  main.dart            Entry point: reads the stored keys, places and shader, then shows the app
  src/api_key.dart     The keys of the sources, entered in the settings
  src/place.dart       The place: location service, or a fixed place on Linux
  src/place_name.dart  The name of the town of a place, and the search of a town
  src/saved_places.dart  The saved places, and the one that the user chose
  src/slow_loading.dart  The setting "Slow loading"
  src/sun.dart         Day or night at a place, from a formula
  src/providers.dart   Riverpod providers: the state that the screens watch
  src/rain/            The forecasts and their clients, with no widget
  src/temperature/     The temperatures of AROME: their client and the GRIB2 reader
  src/ui/              The screen, its graph, its map, its words, the settings
shaders/               The colors of the rain, from the two sources
test/                  Same layout as lib/src
```

Each map of the app is a `PlaceMap` (`src/ui/place_map.dart`): the base
map, the place in the middle, the zoom, and the move to a new place. The rain
and the temperature give only their layers, and tell when they are `ready`.
Until then, and until the style of the base loads, `MapSkeleton` (a light
wave, `src/ui/view_skeleton.dart`) covers the map: the base and the layers show
together. Under each map, a `ColorScale` (`src/ui/color_scale.dart`) gives
the values of its colors; `colorAt` gives the same colors to the graphs.

Each view, rain or temperature, has the same top, `ViewTop`
(`src/ui/rain_parts.dart`): the place line, the `Headline`, then the graph.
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

## Platforms

- Android 15 and later is the platform of the app: `minSdk` is 35. Only
  Android has releases.
- Linux is for tests on the computer, with `mise run local:run-linux` in
  `apps/meteok`. It is temporary
  ([decision 0002](decision/0002-linux-for-tests.md)).
- The code must work on the two. An API that only Android has needs a check
  of the platform, or an answer for Linux: `PlaceSource` gives the place of
  the phone on Android, and a fixed one on Linux.
- Linux needs no package of the system: do not add a plugin that needs one.
- The problems of location do not occur on Linux: test them on the phone, or
  in the widget tests.

## Data

The sources, with one client each
([decision 0008](decision/0008-rain-from-rainbow.md)):

| Source | Client | Gives |
|---|---|---|
| Rainbow | `rainbow_client.dart` | The forecasts for a point, and the map of Now |
| API portal of Météo-France, model AROME | `arome.dart` | The rain maps of +24 h and +48 h |
| API portal of Météo-France, AROME and AROME-PI (WCS) | `temperature_client.dart` | The temperature of the next hour, and the temperature maps ([decision 0012](decision/0012-temperature-from-rainbow-and-arome.md)) |
| Géoplateforme of IGN | `base_map.dart` | The base map, in vector tiles ([decision 0011](decision/0011-plan-ign-vector-in-gray.md)) |
| geo.api.gouv.fr | `place_name.dart` | The name of the town, and the towns of a name |

- Only its client knows the address and the format of a source. The screens
  use the models of the app (`RainForecast`, `HourlyForecast`): another source
  means a new client, and the models stay.
- Rainbow publishes its format as an OpenAPI file, from its docs
  (doc.rainbow.ai).
- `snapshotProvider` is the time of the last data of Rainbow. The graph and
  the tiles of Now follow it: each reading asks for it again.
- Each layer of the map loads its images, and keeps them in the disk cache of
  flutter_map
  ([decision 0009](decision/0009-rain-in-the-layers-of-flutter-map.md)).
- The keys of Rainbow and of the portal are personal: the user enters them,
  and they stay in the private storage of the app, not encrypted while Linux
  is a platform ([decision 0003](decision/0003-token-in-the-code.md)).
- The keys go in a header, never in an address. They are never in a log, in
  an error, in the repository or in a build.
- Android makes no backup of the app (`allowBackup` is false): the keys stay
  on the device.
