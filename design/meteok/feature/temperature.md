# Temperature
- Date: 2026-12-17
- Status: accepted

## Context
The rain tells if the user can go out. The temperature tells how to dress.
The user wants it as the rain: a graph, then a map, for the next hour, +24 h
and +48 h ([decision 0015](../decision/0015-temperature-from-rainbow-and-arome.md)).

## Feature
### Row of views
The six views are in one row, from left to right:

| 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|
| Rain, Now | Rain, +24 h | Rain, +48 h | Temperature, Now | Temperature, +24 h | Temperature, +48 h |

- A slide of the finger to the left shows the next view, a slide to the right
  the one before.
- Two buttons at the top, "Rain" and "Temperature", keep the period: from the
  rain of +24 h, "Temperature" shows the temperature of +24 h.
- The bar at the bottom changes the period, and keeps the rain or the
  temperature.
- The app always starts on the rain of Now.
- No view scrolls: the graph and the map fit in the screen. The map takes the
  space under the graph. In landscape, the map is at the right of the graph.
- A pull down reads the forecast again, on each view: see
  [the loaders](rain-next-hour.md#loaders). On the temperature, it reads the
  map again too.

### Views
| View | Headline | Graph | Map |
|---|---|---|---|
| Now | The temperature now | Now, then each 15 minutes to +1 h, from AROME-PI | Now, then each 30 minutes to +3 h, in a loop, from AROME-PI |
| +24 h | The lowest and the highest | Each hour, from Rainbow | 12 hours after the hour of now, from AROME |
| +48 h | The lowest and the highest | Each hour, from Rainbow | 36 hours after the hour of now, from AROME |

- The graph is a line, with the times under it, each at its place, as the graph
  of the rain.
- The map has the same base, size and zoom as the rain map of its period.
- The map is at the same place as the rain map of its period: the place line,
  the headline and the graph have the same heights and gaps as the rain.
- Before the first graph, a gray line moves at its place, and the map is at
  its own place under it: nothing moves when the data come. Without
  animations, the line does not move.
- A light wave goes over a gray map until the base and the temperatures are
  there: they show together, as on the rain map.
- The map of Now has the loop, the 7 lines and the time of
  [the map of the rain](rain-map.md#rain). Its first line is now, in amber.
  With the animations off, it shows only now.
- The loop goes over a step with no grid. At new steps, the old grids stay
  until the first new one. Then the loop goes over the ones that still load.
- The colors go from blue (cold) to red (hot), the same on the three maps. A
  scale under the map gives the degrees of the colors.
- The line of the graph has the same colors: at each height, the color of its
  degrees. The warmer, the more orange.
- The temperatures are in whole °C.
- Without the key of the portal, the graph of Now and the three maps show the
  card of the key. The graphs of +24 h and +48 h need only Rainbow.
- When a source fails, the view tells it, with a button "Try again", as the
  rain. A refused key has its card: of Rainbow for the graphs of +24 h and
  +48 h, of Météo-France for the graph of Now.
- When the map of a new place or of a new hour fails, the old one goes away.
  When no step has a grid, a sentence on the map tells the problem.

## Examples
- Good: on the rain of +24 h, a tap on "Temperature" shows the temperature of
  +24 h.
- Good: on the temperature of Now, a tap on +48 h shows the temperature of
  +48 h.
- Good: at 14:05, the graph of Now has 14:00, 14:15, 14:30, 14:45 and 15:00.
- Good: at 14:05, the map of Now goes from 14:00 to 17:00, then starts again.
- Bad: the map of the temperature is under the graph, and the user must
  scroll to see it.
- Bad: the app opens on the temperature, because the user left it there.
