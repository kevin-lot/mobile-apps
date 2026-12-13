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
  100 m. A shower is 1 to 3 km wide.
- The app asks for the location permission at the first start. The user
  can give the approximate place only.
- No city search, no saved place.

### Forecast
- The source is the rain forecast of Météo-France for a point
  ([decision 0001](../decision/0001-rain-from-the-meteo-france-app.md)).
- The forecast has 9 steps: 6 steps of 5 minutes, then 3 steps of
  10 minutes. Each step has a level: dry, light, moderate or heavy.
- At some places, Météo-France flags the forecast as not available, but it
  still gives radar data (for example Strasbourg, Grenoble, Biarritz). The
  app shows this forecast, with a note under the map: "The forecast may be
  less precise here". The meaning of the flag is not documented.
- On Linux (tests only), the place is always the middle of Bordeaux.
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

### Screen
- The app bar shows the logo of the app at the top left, then "Rain".
- One loader shows each wait, the same as in Podkast: the logo comes down
  from the top in a disc, and turns until the reading ends.
  - It shows for the first reading, a pull of the screen, Try again, the
    reading of each 5 minutes and the return from the background.
  - While the finger pulls, the logo comes down but does not turn: it turns
    only while a reading runs.
  - The logo of the app bar never turns.
  - Without animations (setting of Android), the logo does not turn.
- Under the app bar: the name of the place and the time of the forecast.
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
  the map have the same height in each view, so the map does not move.
- Under the headline: a graph with one slot for each step. It must be clear
  at a glance, so it has no legend and no list of the hours.
  - The width of a slot is the length of its step.
  - The rain fills its slot from the bottom: the stronger the rain, the
    higher and the darker it is. The slot of a dry step is empty.
  - A step that ended is paler.
  - Under the graph: the start and the end of the forecast.
  - A screen reader reads each change, for example "dry until 14:40, light
    rain until 14:50".

### Problems
The screen tells what happened, then what to do.

| Problem | Buttons |
|---|---|
| The location of the phone is off | Open settings, Try again |
| No position in time, for example indoors | Try again |
| The permission is refused | Try again |
| The permission is refused for ever | Open settings, Try again |
| No forecast at this place (outside France) | Try again |
| No connection, or an error of the API | Try again |
| Météo-France refuses the token: "Meteok may need an update" | Try again |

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
- Bad: at a flagged place, the app shows "No rain forecast here". The
  steps hold radar data: the app shows them, with the note.
- Bad: a list under the headline, as "14:40 to 15:00, moderate rain". The
  user must read it, and its length moves the map.
- Bad: an unknown level in the answer becomes a dry step. The app shows an
  error: a wrong "No rain" is worse than no forecast.
