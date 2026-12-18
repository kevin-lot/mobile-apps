# Temperature
- Date: 2026-12-17
- Status: accepted

## Context
The rain tells if the user can go out. The temperature tells how to dress.
The user wants it as the rain: a graph, then a map, for the next hour, +24 h
and +48 h ([decision 0012](../decision/0012-temperature-from-rainbow-and-arome.md)).

## Feature
### Grid of views
The views are a grid. The finger moves in it:

| | Now | +24 h | +48 h |
|---|---|---|---|
| Top row | Rain | Rain | Rain |
| Bottom row | Temperature | Temperature | Temperature |

- A slide up shows the temperature, a slide down the rain. A slide to the
  left or to the right changes the column, as before.
- A change of column keeps the row: on the temperature of Now, a slide to the
  left shows the temperature of +24 h.
- The bar at the bottom changes the column, and keeps the row.
- The app always starts on the rain of Now.
- No view scrolls: the graph and the map fit in the screen. The map takes the
  space under the graph. In landscape, the map is at the right of the graph.
- A pull down on the rain reads the forecast again. On the temperature, a
  slide down shows the rain.
- The title of the screen tells the row: "Rain" or "Temperature".

### Views
| View | Headline | Graph | Map |
|---|---|---|---|
| Now | The temperature now | Now, then each 15 minutes to +1 h, from AROME-PI | The step of now, from AROME-PI |
| +24 h | The lowest and the highest | Each hour, from Rainbow | 12 hours after the hour of now, from AROME |
| +48 h | The lowest and the highest | Each hour, from Rainbow | 36 hours after the hour of now, from AROME |

- The graph is a line, with the time under it, as the graph of the rain.
- The map has the same base, size and zoom as the rain map of its column.
- The map is at the same place as the rain map of its column: the place line,
  the headline and the graph have the same heights and gaps as the rain.
- Before the first graph, a gray line moves at its place, and the map is at
  its own place under it: nothing moves when the data come. Without
  animations, the line does not move.
- The logo of the app turns in the middle of the map until the base and the
  temperatures are there: they show together, as on the rain map.
- The colors go from blue (cold) to red (hot), the same on the three maps. A
  scale under the map gives the degrees of the colors.
- The line of the graph has the same colors: at each height, the color of its
  degrees. The warmer, the more orange.
- The temperatures are in whole °C.
- Without the key of the portal, the graph of Now and the three maps show the
  card of the key. The graphs of +24 h and +48 h need only Rainbow.
- When a source fails, the view tells it, with a button "Try again", as the
  rain.

## Examples
- Good: on the rain of +24 h, a slide up shows the temperature of +24 h.
- Good: on the temperature of Now, a tap on +48 h shows the temperature of
  +48 h.
- Good: at 14:05, the graph of Now has 14:00, 14:15, 14:30, 14:45 and 15:00.
- Bad: the map of the temperature is under the graph, and the user must
  scroll to see it.
- Bad: the app opens on the temperature, because the user left it there.
