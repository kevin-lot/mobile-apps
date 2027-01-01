# Tips
- Date: 2027-01-01
- Status: accepted

## Context
Meteok has gestures that no button shows, for example the pull that reads the
forecast again. A user finds them only by chance.

## Feature
Settings > Tips opens a page with one view of the app at a time. A swipe to the
side shows the next one. There is no onboarding: the app never opens this page.

| Tip | Gestures, in the order of its animation |
|---|---|
| Rain · Temperature | A swipe to the side changes the view, a pull refreshes: the same on the six views |
| Saved places | A long press moves a place, a swipe removes it |

The line of the place has an arrow that shows its menu: it needs no tip.

The page and the rules of its animations are the ones of Podkast:
[tips of Podkast](../../podkast/feature/tips.md).

- The animations show the widgets of the app (`HourView`, `DayView`,
  `TemperatureView`, `KindButtons`, `ViewBar`, `SavedPlaceTile`) with samples: they read no source and no saved place.
- They show no map: a map needs the network, and it has no gesture.

The tips of Meteok are in `apps/meteok/lib/src/ui/tips/`.

## Examples
- Good: the user opens Tips with no network and no key, and sees each
  animation.
- Bad: an animation reads a forecast, and uses a free request of the user.
