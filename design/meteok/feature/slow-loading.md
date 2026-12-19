# Slow loading
- Date: 2026-12-19
- Status: accepted

## Context
The data often come in less than a second: the user cannot see the loading
animations, nor what they stand for.

## Feature
The settings have a switch, "Slow loading", in the section "Display". It is
off at first, and the app keeps it for the next start.

- Off: each loading animation ends with its data.
- On: each loading animation stays at least 4 seconds. A longer wait gets no
  more time: with data after 6 seconds, the animation ends at 6 seconds.

| Animation | When it counts its 4 seconds |
|---|---|
| The gray graph that moves: bars for the rain, a line for the temperature | The first time that each view shows, also with its data already there |
| The logo on a map | The first time that each map shows |
| The logo at the top of the screen | Each reading of the forecast |

- The data load as before, under the animation. After a new reading, the old
  forecast stays on the screen.
- The 4 seconds count only while the view is on the screen. A view that
  passes by, on the way to another one, does not use them.
- A problem shows at once, not after 4 seconds.
- The other animations do not change: the icon of the headline, the loop of
  the rain on the map, the slides between the views.

## Examples
- Good: the switch is on, and the app starts again. The gray bars and the two
  logos stay 4 seconds, then the forecast and the map show.
- Bad: the switch is on, and the network takes 6 seconds. The animation stays
  10 seconds.
