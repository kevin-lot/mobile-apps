# Rain in the next 48 hours
- Date: 2026-12-12
- Status: accepted

## Context
The rain of the next hour tells if the user can go out now. It does not
help to plan the day or the next one.

The first version showed today and tomorrow, from midnight to midnight. In
the evening, the graph of today was almost empty. A period that starts now
always has its 24 hours.

## Feature
A bar at the bottom of the screen has three buttons:

| Button | Period | Length of a step |
|---|---|---|
| Now | The next hour ([rain in the next hour](rain-next-hour.md)) | 5, then 10 minutes |
| +24 h | The next 24 hours | 1 hour |
| +48 h | The 24 hours after them | 1 hour, then 3 hours |

The first period starts at the hour of now: 22:00 at 22:35. The second one
starts 24 hours later: a view does not repeat the hours of another one.

### Forecast
- The source is the hourly forecast of Météo-France
  ([decision 0006](../decision/0006-days-from-meteo-france.md)).
- It gives each hour for 27 to 40 hours, then blocks of 3 hours: their slots
  in the graph are 3 times as wide.
- The time of an item is the end of its hours. The app reads only the sums of
  1 and 3 hours: outside France, the sums of 6 hours come each 3 hours, so
  they count the same hours twice.
- The app reads it at the first look at +24 h or +48 h. Then it reads the
  forecast of the view on the screen at the same times as for the next
  hour. The problems and their buttons are also the same.
- The level of an hour comes from its rain: light to 2.5 mm, moderate to
  7.6 mm, then heavy.
- Outside France, the app tells that it has no forecast here.
- The snow is not shown: Météo-France does not count it in the rain.

### View of a period
- The headline tells when the rain starts:

  | Rain | Icon | Headline |
  |---|---|---|
  | In the hour of now | Umbrella | Rain this hour |
  | Later | Umbrella | Rain in 5 h |
  | None in +24 h | Sun, or moon at night | No rain for 23 h |
  | None in +48 h | Sun, or moon at night | No rain |
  | Some hours are not known | Clock with an arrow | Some hours are missing |
  | The old forecast has no hour left | Clock with an arrow | No forecast yet |

  - The icons are the ones of the [next hour](rain-next-hour.md). These two
    views are forecasts, so they never show the cloud with its rain.
  - The sun or the moon is the one of now, not of the period: 24 hours have a
    day and a night.
  - "Rain in" counts from now, also in +48 h. A wait of less than 1 hour
    shows "1 h": the forecast is not precise to the minute.
  - "No rain for" counts from now to the end of the period: 24 hours in the
    first half of an hour, then 23.
- When Météo-France does not give the rain of some hours, and the others are
  dry, the headline is "Some hours are missing": a wrong "No rain" is worse
  than no forecast.
- Beside it: the lowest and the highest temperature of the period.
- The graph has a slot for each step. The slots are the same as for the next
  hour. An hour with no rain value has no slot, and its place stays
  free: it does not look like a dry hour, that has an empty slot.
- Under the graph: a time each 6 hours, each at its place, with no
  temperature. The two periods have the same times at the same places.
- Then the [map](rain-map.md) of the middle of the period.

## Examples
- Good: at 22:35, rain comes at 04:00. The view +24 h starts at 22:00 and
  shows "Rain in 5 h".
- Good: at 22:35, no rain until 08:00 in two days. The view +24 h shows "No
  rain for 23 h", and +48 h shows "Rain in 33 h".
- Bad: at 22:35, the graph starts at midnight: almost all of it is empty.
- Bad: the first 24 hours have rain, and +48 h shows "No rain for 48 h".
