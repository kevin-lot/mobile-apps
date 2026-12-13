# 0008. The rain comes from Rainbow
- Date: 2026-12-13
- Status: accepted

## Context
The forecasts came from the private API of the Météo-France app
([decision 0001](0001-rain-from-the-meteo-france-app.md),
[decision 0006](0006-days-from-meteo-france.md)). It has no documentation,
and it can stop without a notice. Its first step can start 7 minutes after
now: it does not tell if it rains now.

On 2026-12-13, a shower crossed Bordeaux. We compared the sources with the
radar images of RainViewer. Neither Météo-France nor Rainbow told it before.
So this decision is not about the precision: one case does not prove it.

## Decision
| Data | Source |
|---|---|
| Graph of Now, each minute | Rainbow, Nowcast API |
| Map of Now, each 10 minutes | Rainbow, Tiles API |
| Graphs of +24 h and +48 h, each hour | Rainbow, Weather API |
| Maps of +24 h and +48 h | AROME, as in [decision 0007](0007-maps-of-the-days-from-arome.md) |
| Name of the place | geo.api.gouv.fr: Rainbow does not give it |

- The tiles of Rainbow stop after 4 hours. So the two large maps stay on
  AROME: the three views look the same.
- The user enters the key of Rainbow in the settings. It is stored as the
  key of the portal ([decision 0003](0003-token-in-the-code.md)). The public
  token of decision 0003 goes away.
- The free plan has 10,000 requests for each month, with no bank card. A
  request for the time of the last data (the snapshot) is free.
- A tile never changes for its address. flutter_map keeps it on the disk: a
  new reading asks only for the tiles of a new snapshot
  ([decision 0009](0009-rain-in-the-layers-of-flutter-map.md)).
- The tiles have the zoom 7: one pixel is about 900 m, and the data has
  cells of 1 km. One or two tiles cover the map at Bordeaux.
- The sources get the position to about 100 m, not the exact one.
- The map of Now has the palette 4 of Rainbow: blue, green, yellow, then
  red, as AROME.

This decision replaces decisions 0001, 0004 and 0006, the token of decision
0003, and the map of Now of decision 0007.

## Other options
- PIAF of Météo-France: official, but each step is a map to decode.
- The radar of RainViewer: free and with no key, but with no forecast.
- Rainbow only, with no map for +24 h and +48 h: one key less, but the views
  would not look the same.
- Météo-France for the name of the place: one more request to the API that we
  leave.

## Consequences
- Without the key of Rainbow, the app has no forecast: it shows a button to
  the settings.
- The quota is for the account, not for the phone. When it is used, the app
  tells it.
- The forecast is not for France only. Outside France, the place has no name,
  and the maps of AROME stop near the borders.
- The minute forecast and the hourly one are two products: they can disagree.
  It was the case on 2026-12-13, with rain now and a dry day. So the minutes
  replace the first 4 hours of the hourly forecast.
- The snow counts as rain: Rainbow gives one rate for the two.
- Rainbow must be named in the settings: "Powered by Rainbow.ai".
