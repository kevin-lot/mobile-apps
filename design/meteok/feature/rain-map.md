# Rain maps
- Date: 2026-12-11
- Status: accepted

## Context
The graph tells when the rain comes at the place. The map shows where the
rain is around it, and where it goes
([decision 0008](../decision/0008-rain-from-rainbow.md) for the rain of
the next hour, [decision 0007](../decision/0007-maps-of-the-days-from-arome.md)
for the one of the next 48 hours,
[decision 0011](../decision/0011-plan-ign-vector-in-gray.md) for the base).

## Feature
### Map
- Each view has its map, under the graph, when a forecast shows. The less
  precise the forecast, the larger the map: a rain that comes sooner or later
  than planned is still on it.

| View | Rain on the map | Source | Width on a phone |
|---|---|---|---|
| Now | 7 steps, one each 10 minutes: 3 before now, the one of now, 3 after it | Rainbow | About 80 km |
| +24 h | 1 step: 12 hours after the hour of now | AROME | About 650 km |
| +48 h | 1 step: 36 hours after the hour of now | AROME | About 1300 km |

- The place of the phone is in the middle of the map, to about 1 km. When
  the phone moves, the map follows it at the next reading.
- No mark on the place: it is always in the middle.
- The map is fixed: the finger does not move or zoom it. A pull of the
  screen still reads the forecast again.
- Each view keeps its map while the app is open, also while the temperature
  shows: a view that comes back shows its base and its rain at once. The
  tiles show with no fade.
- The base is Plan IGN in vector tiles, in gray, the same in light mode and
  in dark mode ([decision 0011](../decision/0011-plan-ign-vector-in-gray.md)).
- The map takes the height under the graph: no view scrolls
  ([temperature](temperature.md#row-of-views)). In landscape, it is at the
  right of the graph.
- No attribution on the map: the settings show the sources. Before a change
  of the base, check its licence, and put its source in the settings.
- A screen reader says "Map of the rain around you", "Map of the rain in 12
  hours" or "Map of the rain in 36 hours". The graph gives the rain in
  words.

### Rain
- The rain has the colors of a radar, the same on the three maps: blue, green,
  yellow, red, then purple for the strongest
  ([decision 0010](../decision/0010-one-palette-for-the-rain.md)). They do not
  change in dark mode.
- A legend under each map gives the colors and their rain in mm/h, from the
  dBZ of the palette by the law of Marshall and Palmer (Z = 200 R^1.6). The
  bars of the graphs have the same colors.
- A light wave goes over a gray map until the base and the rain are there: they
  show together. A source that fails stops the wait. Once shown, the map stays:
  new data replace the old ones on it.
- The data: the raw values of Rainbow, and
  `REFLECTIVITY_MAX_DBZ__GROUND_OR_WATER_SURFACE` of AROME, from the last run
  of the model.
- The steps of Now before the last data of Rainbow are what it saw. The ones
  after it are its forecast.
- The map of Now is made of tiles. A step with a missing tile counts as a step
  with no image: half of a map would look like dry weather.
- The map of Now shows each step for 1 second, in a loop. At its top, one
  line for each step, always 7: full to the step on the screen, empty after
  it. After the last step, the loop starts again with one full line.
- The time of the step is under its line, and goes on with it. It is as wide as
  the line, with no icon. A larger text gets smaller to stay in it.
- The line in the middle is now: it is amber, and darker until its step.
- The lines have a dark track in light mode too: the base is always light.
- +24 h and +48 h have one step, so no lines: their place stays empty. The
  time shows under it, at the top left, with the calendar of the button of the
  view. The hour can be on another day, so the day is before it: "Sun 10:00".
- With the animations off, the map of Now shows one step only, the
  one of now, with no lines: its time is at the top left, with a clock. If it
  has no image, the next one that has one.
- The layers of flutter_map put the rain at its place
  ([decision 0009](../decision/0009-rain-in-the-layers-of-flutter-map.md)).
  The tiles of Rainbow have the grid of the base. The shader puts each row of
  the image of AROME at its place.
- AROME covers France and its neighbours. Out of its zone, the map shows no
  rain.
- The key goes in a header of the request, never in its address.
- Without the key of the API portal, the maps of +24 h and +48 h show the
  base only, and under it: "The rain on the map is not available now". The
  card "Enter the Météo-France API key to see the rain on the map" is at the
  top of the screen, with the other cards: see
  [Problems](rain-next-hour.md#problems).
- The map of Now needs only the key of Rainbow, as its graph.
- When Météo-France refuses the key (401 or 403), for example after its end
  date, these two maps show the base only, with the same sentence. The card
  says "Météo-France refused the API key for AROME". The app asks again at
  each new reading of the forecast.
- The image of AROME stays 1 hour on the disk, also with a new key. A reading
  after it loads a new one.
  For Now, a new reading loads only the tiles that new data changes, and the
  ones that failed. The others come from the disk.
- The old image of a step stays until the new one comes, also after an error.
  The image of AROME of another place goes away after an error.
- A lost connection counts as a missing image: flutter_map shows a transparent
  tile for it, and `RainTileClient` changes this.
- While the app asks Rainbow for new data, the map of Now keeps its steps: new
  steps of the old data would cost requests for nothing.
- The server refuses some of the connections that open at the same time:
  the app tries again, 3 times at most.
- The images come one after the other. The loop goes over a step with no
  image, and its line stays. An image that is empty or cut counts as no
  image.
- When no step has an image, the map shows the base only, and under it:
  "The rain on the map is not available now". If not, it looks like dry
  weather.
- In the background, or under another screen, the loop stops.

## Examples
- Good: at the step of 15:00, the fourth line is full, and "15:00" is under it.
- Bad: "15:00" is wider than its line, and goes under the next one.
- Good: the phone is in Lyon. The map shows Lyon in its middle, with the
  main roads around it.
- Good: a rain of 26 dBZ is green on the map of Now and on the one of +24 h.
- Good: the image of 15:00 does not load. The loop goes from 14:50 to
  15:10.
- Good: a shower is west of Lyon. The map shows it go east over Lyon, from
  14:30 to 15:30, with the amber line at 15:00.
- Good: rain comes in 17 hours, and the map of +24 h shows the one in 12
  hours. The place is dry on the map, and the rain that comes is west of it.
- Bad: the portal refuses its key, and the map of Now tells it.
- Bad: a finger on the map moves it, and the place is no longer in the
  middle.
