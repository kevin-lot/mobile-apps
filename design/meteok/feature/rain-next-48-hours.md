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
| Now | The next hour ([rain in the next hour](rain-next-hour.md)) | 5 minutes |
| +24 h | The next 24 hours | 1 hour |
| +48 h | The 24 hours after them | 1 hour |

The first period starts at the hour of now: 22:00 at 22:35. The second one
starts 24 hours later: a view does not repeat the hours of another one.

### Change of view
- A tap on a button, or a slide of the finger. The views are pages in the
  order of the bar: a slide to the left shows the next one, a slide to the
  right the one before. Nothing comes after +48 h or before Now.
- The page follows the finger. After a tap, the pages slide to the view,
  and the bar shows the end view at once. Without animations (setting of
  Android), the view changes at once.
- Each column keeps its loader and its pull: a pull on the rain reads the
  forecast again.
- Under each view of the rain, a slide up shows its temperature
  ([temperature](temperature.md)).

### Forecast
- The source is the hourly forecast of Rainbow
  ([decision 0008](../decision/0008-rain-from-rainbow.md)).
- The time of an item is the start of its hour. The app asks for 49 hours:
  the two periods, and one more when the hour changes.
- The first hours, about 4, have the rain of the minute forecast, with the
  strongest level of their minutes, as in Now. The two forecasts are made
  apart: without this, Now can show rain and +24 h a dry day. With no minute
  forecast, the hours stay as they are.
- The app reads it at the first look at +24 h or +48 h, also when a slide
  of the finger starts to show it. Then it reads the forecast of the view on
  the screen at the same times as for the next hour. The problems and their
  buttons are also the same.
- The level of an hour comes from its rain: dry under 0.1 mm, light to
  2.5 mm, moderate to 7.6 mm, then heavy. The snow counts as rain.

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
- When Rainbow does not give the rain of some hours, and the others are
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
- Good: Now shows rain until 14:28, and the first two hours of +24 h are wet.
- Bad: the first 24 hours have rain, and +48 h shows "No rain for 48 h".
