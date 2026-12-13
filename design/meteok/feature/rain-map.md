# Rain maps
- Date: 2026-12-11
- Status: accepted

## Context
The graph tells when the rain comes at the place. The map shows where the
rain is around it, and where it goes
([decision 0004](../decision/0004-rain-map-from-arome-pi.md) for the rain of
the next hours, [decision 0007](../decision/0007-maps-of-the-days-from-arome.md)
for the one of the next 48 hours,
[decision 0005](../decision/0005-plan-ign-for-the-map.md) for the base).

## Feature
### Map
- Each view has its map, under the graph, when a forecast shows. The less
  precise the forecast, the larger the map: a rain that comes sooner or later
  than planned is still on it.

| View | Rain on the map | Model | Width on a phone |
|---|---|---|---|
| Now | 7 steps, one each 15 minutes: 3 before now, the quarter of now, 3 after it | AROME-PI | About 80 km |
| +24 h | 1 step: 12 hours after the hour of now | AROME | About 650 km |
| +48 h | 1 step: 36 hours after the hour of now | AROME | About 1300 km |

- The place of the phone is in the middle of the map, to about 1 km. When
  the phone moves, the map follows it at the next reading.
- No mark on the place: it is always in the middle.
- The map is fixed: the finger does not move or zoom it. A pull of the
  screen still reads the forecast again.
- The base is Plan IGN, in its colors, the same in light mode and in dark
  mode.
- No attribution on the map: the settings show the sources. Before a change
  of the base, check its licence, and put its source in the settings.
- A screen reader says "Map of the rain around you", "Map of the rain in 12
  hours" or "Map of the rain in 36 hours". The graph gives the rain in
  words.

### Rain
- The rain is the rain rate of the model, in the colors of a radar, on the
  base: `TOTAL_PRECIPITATION_RATE__GROUND_OR_WATER_SURFACE` of AROME-PI,
  `REFLECTIVITY_MAX_DBZ__GROUND_OR_WATER_SURFACE` of AROME. The server gives
  the last run of the model.
- The time of the step shows at the top left of the map, with the icon of
  the button of the view: a clock for Now, a calendar for +24 h and +48 h.
  Their hour can be on another day, so the day is before it: "Sun 10:00".
- The map of Now shows each step for 1 second, in a loop. Above the time,
  one line for each step, always 7: full to the step on the screen, empty
  after it. After the last step, the loop starts again with one full line.
- The line in the middle is now: it is amber, and darker until its step.
- The lines have a dark track in light mode too: the base is always light.
- The time is at the same place on the three maps. +24 h and +48 h have
  one step, so no lines: their place stays empty.
- With the animations off, the map of Now shows one step only, the
  one of now, with no lines. If it has no image, the next one that has one.
- The rain covers all the map. The pixels of the image are square in
  degrees: with other proportions, the server leaves a part of the image
  empty and moves the rain. The app then stretches the image on the map.
- The stretch is exact in the middle, where the place is. At the top and at
  the bottom of the map of +48 h, the rain can be 5 pixels (about 18 km)
  from its place.
- The models cover France and its neighbours. Out of their zone, the map
  shows no rain.
- The key goes in a header of the request, never in its address.
- Without the key of the API portal, the map shows the base only, and
  under it: "Enter the Météo-France API key to see the rain on the map",
  with a button to the settings.
- One key opens the two models, when the user subscribes to AROME and to
  AROME-PI on the portal before they make it. The settings tell it.
- When Météo-France refuses the key for the model of a map (401 or 403), for
  example after its end date, this map shows the base only, and under it:
  "Météo-France refused the API key for AROME. Check it in the settings",
  with the same button. The app asks again at each new reading of the
  forecast.
- A new key or a new reading of the forecast loads the images again. The
  old image of a step stays until the new one comes, also after an error.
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
- Good: the phone is in Lyon. The map shows Lyon in its middle, with the
  main roads around it.
- Good: the image of 15:00 does not load. The loop goes from 14:45 to
  15:15.
- Good: a shower is west of Lyon. The map shows it go east over Lyon, from
  14:15 to 15:45, with the amber line at 15:00.
- Good: rain comes in 17 hours, and the map of +24 h shows the one in 12
  hours. The place is dry on the map, and the rain that comes is west of it.
- Bad: a key opens AROME-PI only, and the map of Now tells that the key is
  refused.
- Bad: a finger on the map moves it, and the place is no longer in the
  middle.
