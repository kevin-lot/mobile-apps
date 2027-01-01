# Tips
- Date: 2027-01-01
- Status: accepted

## Context
Meteok has gestures that no button shows, for example the pull that reads the
forecast again. A user finds them only by chance.

## Feature
Settings > Tips opens a page with one gesture at a time. A swipe to the side
shows the next one. There is no onboarding: the app never opens this page.

| Tip | Gesture |
|---|---|
| Change the view | A swipe to the side: the six views are in one row |
| Refresh the weather | A pull |
| See the weather of another place | A tap on the name of the place, then on a place |
| Arrange your places | A long press moves a place, a swipe removes it |

The page and the rules of its animations are the ones of Podkast:
[tips of Podkast](../../podkast/feature/tips.md).

- The animations show the widgets of the app (`HourView`, `DayView`,
  `TemperatureView`, `KindButtons`, `ViewBar`, `PlaceTile`, `SavedPlaceTile`)
  with samples: they read no source and no saved place.
- They show no map: a map needs the network, and it has no gesture.

The tips of Meteok are in `apps/meteok/lib/src/ui/tips/`.

## Examples
- Good: the user opens Tips with no network and no key, and sees each
  animation.
- Bad: an animation reads a forecast, and uses a free request of the user.
