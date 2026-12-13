# 0004. The rain map shows AROME-PI on OpenStreetMap
- Date: 2026-12-11
- Status: replaced by [0008](0008-rain-from-rainbow.md)

## Context
The graph tells when the rain comes at the place. It does not show where
the showers are, and where they go. A map shows this.

The radar of Météo-France (open data, API "Données Radar") gives only the
last image, in BUFR or HDF5. No Dart package reads these formats.
RainViewer gives a radar map with no key, but its free tiles stop at zoom 7
and it is not Météo-France.

## Decision
### Rain
- The rain layer comes from AROME-PI, the immediate forecast of
  Météo-France: the WMS of the API portal gives ready images.
- The map shows the steps of the next hour, one after the other, in a
  loop.
- The key of the API portal is entered in the settings
  ([decision 0003](0003-token-in-the-code.md)).

### Map
- The base map is the standard tiles of OpenStreetMap, with the name of
  the app in the user agent, as its tile policy asks.
- The tiles are in grays: pale in light mode, dark in dark mode. The rain
  shows on them.
- The map is under the graph. It is fixed, with the place in its middle,
  with about 30 to 40 km around it. No mark on the place.
- The map shows the attribution: OpenStreetMap contributors, Météo-France.

## Other options
- The radar of Météo-France: the observation, but only the last image, and
  a decoder of HDF5 or BUFR to write.
- RainViewer: no key, but blurred at the scale of a town, and not
  Météo-France.
- A paid base map (Thunderforest, MapTiler): a second account, for a
  personal app.

## Consequences
- The map needs a key of the API portal. Without it, the map shows the
  base only.
- AROME-PI is a forecast model that uses the radar. It is not the
  observation of the radar.
