# 0012. The temperature comes from Rainbow, AROME and AROME-PI
- Date: 2026-12-17
- Status: accepted

## Context
The user wants the temperature as a second row of views, under the rain:
the next hour, +24 h and +48 h, each with a graph and a map, as the rain.

Three sources give the temperature at 2 m above the ground (the air, as a
weather station measures it):

| | Rainbow | AROME | AROME-PI |
|---|---|---|---|
| Graph | Each hour, in the answer that the app reads already | Each hour, one request for each point | Each 15 minutes, one request for each point |
| Map | No | Each hour, 51 hours | Each 15 minutes, 6 hours |

## Decision
| Temperature | Source |
|---|---|
| Graph of the next hour | AROME-PI: now, then each 15 minutes to +1 h |
| Graph of +24 h and +48 h | Rainbow: each hour |
| Map of the next hour | AROME-PI: the step of now |
| Map of +24 h and +48 h | AROME: the middle of the period, as the rain |

- The app asks the Web Coverage Service (WCS) of the portal for the raw
  values in GRIB2, and gives them its own colors. The images of the Web Map
  Service (WMS) have contour lines and numbers on them.
- The large maps use the grid of AROME at 0.025°: all of France is about
  1.4 MB. The map of the next hour uses the grid of AROME-PI at 0.01°.
- A point of a graph is the value of the cell of the place in a small zone:
  the WCS does not give one point.
- The WCS needs the run of the model in the name of the data. The app tries
  the last runs, from the newest, until one answers.
- The key is the one of the portal, as for the rain maps.

## Other options
- All from Rainbow: Rainbow has no temperature map, and only one value each
  hour.
- All from Météo-France: 13 requests more for each day, and the portal has a
  limit of requests for each minute.
- The images of the WMS: no decoding, but contour lines and numbers on the
  map.

## Consequences
- The graph of the next hour needs 5 requests, the map one more.
- Without the key of the portal, the temperature row has the graphs of +24 h
  and +48 h only.
- Rainbow and AROME can disagree by a degree or two between the graph and
  the map.
