# 0005. The base of the rain map is Plan IGN
- Date: 2026-12-12
- Status: replaced by [0011](0011-plan-ign-vector-in-gray.md)

## Context
[Decision 0004](0004-rain-map-from-arome-pi.md) puts the rain on
OpenStreetMap, in grays, dark in dark mode. The dark map is not pleasant,
and the pale one is dull. The tile policy of OpenStreetMap asks for an
attribution on the map, and not behind a button: it takes space on a small
map.

## Decision
This decision replaces the part "Map" of decision 0004 for the tiles, the
colors and the attribution. The size, the place and the zoom stay.

- The base map is Plan IGN, in its colors, from the tile service of the
  Géoplateforme. It needs no key.
- The map has the same colors in light mode and in dark mode.
- No attribution on the map. The settings show the sources: Météo-France
  and IGN. The Licence Ouverte of Plan IGN asks for the source, but not for
  a place on the map.

## Other options
- Plan IGN in pale grays: the rain shows more, but the map is less
  pleasant.
- OpenStreetMap in its colors: the green of the forests hides the rain.
- OpenStreetMap France and OpenTopoMap: too many names or too dark.
- CARTO: it needs a key.
- A choice of the base map in the settings: one good map is simpler.

## Consequences
- The main roads are orange, near the color of a strong rain.
- The app asks IGN for its tiles, and no longer OpenStreetMap.
- A new base map needs a check of its licence, and its source in the
  settings.
