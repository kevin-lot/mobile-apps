# 0009. The rain is in the layers of flutter_map
- Date: 2026-12-13
- Status: accepted

## Context
The app put the images of the rain over the map with its own code: the place
of each tile, the size of the image of AROME, and a cache in memory.

- Nothing but our own tests told that the rain was at its place.
- The image of AROME is in EPSG:4326, and the map is in EPSG:3857. One image
  was exact in the middle, but it moved the rain by up to 5 km at the top and
  at the bottom of the map of +24 h, and by up to 18 km for +48 h.
- A new view made a new map: the base came first, then the rain.

## Decision
### The plugin
We keep `flutter_map`. On 2026-12-13, we compared it with the others:

| Plugin | Why not |
|---|---|
| `maplibre` | Version 0.4: its engine is new, and a map uses more graphics memory each time on Android (open issue). To look at again later |
| `maplibre_gl`, `mapbox_maps_flutter`, `google_maps_flutter` | Not on Linux, where we test. The last two need the service of their company |
| `flutter_osm_plugin`, `arcgis_maps` | Not on Linux, and few users |

### The layers
| Rain | Layer |
|---|---|
| Rainbow | `TileLayer`, one for each step: the same grid as the base map |
| AROME | `AromeLayer`: an `OverlayImageLayer` with our `MercatorOverlayImage` |

- The WMS of AROME has only EPSG:4326: it refuses the coordinates of
  EPSG:3857. So a `TileLayer` with `wmsOptions` is not possible.
- `OverlayImage` of flutter_map puts the corners of an image at their place, and
  stretches the pixels between them. `MercatorOverlayImage` has the same base
  class, `BaseOverlayImage`. It draws the image in slices of 0.1 degree, and
  flutter_map gives the place of each slice: the rain is at some metres.
- `AromeLayer` is on its own, as a `TileLayer`: it gets a time, reads the part
  of the map that shows, and loads its image.
- The image stays in the zone of the model: the WMS refuses one that goes out
  of it, for example at Strasbourg on the map of +48 h.

### The refresh
- Each view keeps its map while the app is open.
- The base tiles show with no fade, and with no grid behind them.
- flutter_map keeps the tiles of the base map and of Rainbow on the disk, as
  long as the headers of their server permit it. At each start of the app, it
  removes the least recently used ones over 100 MB.
- The images of AROME are in the same cache, for 1 hour. The server gives no
  end, and the default of flutter_map is 7 days: a new run would not show.

## Other options
- One `TileLayer` for all the steps, with a new address for each step: the
  loop would wait for the tiles at each step.
- AROME in bands of 2 degrees, each one an `OverlayImage`: less code, but 3 to
  6 requests for a map, and the rain at 1 km from its place.
- AROME in a `TileLayer`, with our own `TileProvider` that draws each tile
  again in Mercator: more code, for the same result.

## Consequences
- The app has no formula for a place on the map: `MapCamera` gives it.
- `AromeImage` and `MercatorOverlayImage` are our code, on the public classes of
  flutter_map. Look at them when flutter_map has a new major version.
- flutter_map does not tell when a layer has all its tiles, and a missing one
  is transparent, as dry weather. `_RainTiles` follows them, and `AromeLayer`
  tells the same: the loop goes over a step that is not full.
- Before a new layer, look for it in flutter_map first.
