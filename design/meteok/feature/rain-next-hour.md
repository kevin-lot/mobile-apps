# Rain in the next hour
- Date: 2026-12-11
- Status: accepted

## Context
The user lives in a place with frequent and short showers. The most
important information is "rain in 10 minutes" or "the rain stops in 15
minutes". A forecast of the day does not give it.

## Feature
The app opens on the view "Now": the rain of the next hour where the phone
is. The bar at the bottom shows the other views
([rain in the next 48 hours](rain-next-48-hours.md)).

### Place
- The app uses the position of the phone (GPS), at an accuracy of about
  100 m. A shower is 1 to 3 km wide. The sources get it rounded to 100 m.
- The name of the town comes from geo.api.gouv.fr, asked again only when the
  phone moves. Outside France, or with no answer, the place has no name.
- The app asks for the location permission at the first start. The user
  can give the approximate place only.
- The user can also choose a [saved place](saved-places.md).

### Forecast
- The source is the minute forecast of Rainbow for a point
  ([decision 0008](../decision/0008-rain-from-rainbow.md)). It needs a key,
  that the user enters in the settings, or from its card.
- The forecast starts at the minute of the reading. The app uses 60 minutes
  of the 240 that Rainbow gives.
- Each minute has a level, from its rain in mm/h: dry under 0.1, light to
  2.5, moderate to 7.6, then heavy. The snow counts as rain.
- A position must come in 20 seconds. Android can give at once a position of
  the last 2 minutes: while the phone does not move, it may find no new
  one.
- The app reads the place and the forecast again:
  - each 5 minutes while the app is in front, never in the background;
  - when the app comes back from the background. A dialog of Android, as
    the permission, or the notification shade does not count;
  - when the user pulls the screen down.
- When a new reading fails, the problem shows above the old forecast: the
  user knows that the forecast is not new.

### Loaders
The same rule for the six views:

| Wait | Gray graph | Wave on the map | Logo at the top |
|---|---|---|---|
| The first time that a view shows | Yes | Yes | No |
| A refresh by hand: a pull, Try again | Yes | Yes | Yes |
| A refresh by the app: each 5 minutes, the return from the background | No | No | Yes |

- The gray graph moves at the place of the real one: bars for the rain, a
  line for the temperature.
- A light wave goes over the gray map, at the speed of the graph, until the
  base and its data are there: they show together.
- The logo comes down from the top in a disc, as in Podkast. It always means
  an update. While the finger pulls, it does not turn: it turns only while a
  reading runs. The logo of the app bar never turns.
- A refresh by the app keeps the old forecast on the screen.
- When a refresh by hand fails, the old forecast comes back, under the
  problem.
- Without animations (setting of Android), nothing moves.

### Screen
- The app bar shows the logo of the app at the top left, then the buttons
  "Rain" and "Temperature" ([row of views](temperature.md#row-of-views)), then
  the button of the settings.
- Under the app bar: the name of the place and the time of the data of
  Rainbow.
- The headline tells the next change, from the steps still to come:

  | Rain | Icon | Headline | Time beside |
  |---|---|---|---|
  | None in the hour | Sun, or moon at night | No rain for 58 min | 15:30 |
  | Later | Umbrella | Rain in 8 min | 14:40 |
  | Now | Cloud with its rain | Rain stops in 13 min | 14:45 |
  | Now, to the end | Cloud with its rain | Rain for 58 min | 15:30 |
  | The forecast ended | Clock with an arrow | Updating | |

  - The icons move:
    - The drops fall from the cloud. The stronger the rain, the more drops
      there are, and the faster they fall.
    - The umbrella opens and closes, its point up.
    - The rays of the sun come and go. So do the stars behind the moon, each
      one at its own speed.
    - The clock does not move. With the animations off, no icon moves.
  - The drops and the umbrella have the color of the rain: the stronger it
    is, the darker they are.
  - The sun shows from the sunrise to the sunset at the place, the moon after
    it. They tell that it does not rain, not that the sky is clear. The app
    finds the place of the sun with a formula, with no request.
  - The headline gives the minutes. The time of the same change shows
    beside it, with a clock. A screen reader says "until 15:30" or "at
    14:40".
  - A wait of less than 1 minute shows "1 min".
- The headline is on one line: a long one is smaller. All the parts above
  the map have the same height in each view, so the map does not move. A card
  at the top comes first: when one shows in a view only, for example the key
  of the API portal, the parts under it go down.
- Under the headline: a graph with one slot for each step. It must be clear
  at a glance, so it has no legend and no list of the hours.
  - A slot is 5 minutes, with the strongest level of its minutes. The
    headline is exact to the minute.
  - The rain fills its slot from the bottom: the stronger the rain, the
    higher it is. The slot of a dry step is empty.
  - A bar has the color of its rain on the map and in its legend
    ([decision 0010](../decision/0010-one-palette-for-the-rain.md)): blue
    for light rain, yellow and orange for moderate, red for heavy.
  - A step that ended is paler.
  - Under the graph: the start and the end of the forecast.
  - A screen reader reads each change, for example "dry until 14:40, light
    rain until 14:50".

### Problems
The screen tells what happened, then what to do. What only the user can set
has a card (`SetupCard`, the same as in Podkast). The cards show all together,
at the top of the screen, under the bar of the title: one for the location, one
for each key. Each one goes when its thing is set. A pull of the screen also
reads again.

| Card | Button |
|---|---|
| The location of the phone is off | Turn on: the settings of Android |
| The permission is refused | Allow access: the question of Android |
| The permission is refused for ever | Open settings: the app in Android |
| No key of Rainbow, or a refused one | Enter the key: the page of the keys, where the section of Rainbow blinks |
| +24 h and +48 h: no key of the API portal, or a refused one | Enter the key: the same, for Météo-France |
| Temperature of Now: no key of the API portal, or a key with no access to AROME-PI | Enter the key: the same |

The page of the keys (Settings > Online > API keys) has a section for Rainbow and
one for Météo-France. Each one tells what the key gives. With no key, or
when a card opens the page, it tells how to get one, with a link that opens
the website. One key of Météo-France
opens AROME and AROME-PI. With no key, it has the field and Save. With a key, it has
only Remove, after a question: to change a key, remove the old one first.

The other problems are a text with a button:

| Problem | Button |
|---|---|
| No position in time, for example indoors | Try again |
| No forecast at this place | Try again |
| The free requests are used | Try again |
| No connection, or an error of the API | Try again |

## Examples
- Good: at 14:32, the steps are dry, then moderate from 14:40 to 15:00.
  The headline is "Rain in 8 min", and the slots from 14:40 to 15:00 are
  full at about two thirds.
- Good: at 14:32, all the steps are dry to 15:30. The headline is "No rain
  for 58 min", with 15:30 beside it.
- Good: the step of 14:30 was heavy, and it is 14:36. The step ended, so
  the headline is "No rain".
- Bad: the headline says "Rain for the next hour", but the forecast ends
  in 40 minutes. It says "Rain for 40 min".
- Bad: the headline says "Rain in 0 min". The rain is still to come, so the
  wait is at least 1 minute.
- Bad: a list under the headline, as "14:40 to 15:00, moderate rain". The
  user must read it, and its length moves the map.
- Bad: a minute with no rain value becomes a dry step. The app shows an
  error: a wrong "No rain" is worse than no forecast.
