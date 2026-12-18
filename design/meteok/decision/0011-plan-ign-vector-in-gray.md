# 0011. The base map is Plan IGN in vector tiles, in gray
- Date: 2026-12-17
- Status: accepted

## Context
[Decision 0005](0005-plan-ign-for-the-map.md) puts Plan IGN on the maps, in
its colors, as raster tiles. The user finds this map ugly: the forests, the
roads and the names have strong colors, near the ones of the rain. The
temperature maps
([decision 0012](0012-temperature-from-rainbow-and-arome.md)) add a second
layer of colors on it.

The Géoplateforme also gives Plan IGN as vector tiles, with styles: `standard`,
`gris`, `attenue` and others. It needs no key.

## Decision
This decision replaces decision 0005 for the tiles and the colors. The
attribution in the settings stays.

- The base map is Plan IGN in vector tiles, with the style `gris` of the IGN.
- The package `flutter_map_vector_tiles` draws it in a layer of flutter_map.
- The style, its fonts and its icons come from the Géoplateforme, with the
  tiles. The package keeps them on the disk.
- The map has the same colors in light mode and in dark mode.

## Other options
- Plan IGN in raster tiles, as before: no new package, but its colors stay.
- `vector_map_tiles`: the best-known package, but only a beta supports
  flutter_map 8.
- `flutter_map_maplibre`: native MapLibre, fast, but version 0.1 and native
  code on each platform.
- A base map of CARTO or Stadia: it needs a key, or other conditions of use.

## Consequences
- One more package: `flutter_map_vector_tiles`, with no native code. It works
  on Android and on Linux.
- The map shows nothing until the style loads, on the first start with no
  disk cache.
- A change of the style is one name in the code: `gris`, `attenue` or
  `standard`.
