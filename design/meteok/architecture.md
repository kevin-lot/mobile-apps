# Architecture of Meteok

Meteok is the weather app (`apps/meteok`): the rain where the phone is.

```
lib/
  main.dart            Entry point: reads the stored key, then shows the app
  src/place.dart       The place: location service, or a fixed place on Linux
  src/sun.dart         Day or night at a place, from a formula
  src/portal_key.dart  The key of the API portal, entered in the settings
  src/providers.dart   Riverpod providers: the state that the screens watch
  src/rain/            The forecasts and their clients, with no widget
  src/ui/              The screen, its graph, its map, its words, the settings
test/                  Same layout as lib/src
```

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

## Data from Météo-France

Two sources, with one client each:

| Source | Client | Gives |
|---|---|---|
| API of the Météo-France app | `meteo_france_client.dart` | The forecasts for a point: the graphs |
| API portal, models AROME and AROME-PI | `arome.dart` | The images of the rain: the maps |

- Only its client knows the address and the format of a source. The screens
  use the models of the app (`RainForecast`, `HourlyForecast`): another source
  means a new client, and the models stay.
- The API of the app is private and has no documentation. It can change or
  stop without a notice ([decision 0001](decision/0001-rain-from-the-meteo-france-app.md)).
- Its token is public, in the code. The key of the portal is personal: the
  user enters it, and it stays in the private storage of the app, not
  encrypted while Linux is a platform
  ([decision 0003](decision/0003-token-in-the-code.md)).
- The token and the key are never in a log or in an error. The key is never
  in the repository or in a build.
- Android makes no backup of the app (`allowBackup` is false): the key stays
  on the device.
