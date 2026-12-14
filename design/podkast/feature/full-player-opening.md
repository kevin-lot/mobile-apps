# Full player opening
- Date: 2026-12-10
- Status: accepted

## Context
The full player opens from the compact player. In portrait, the compact
player is a bar at the bottom of the screen. In landscape, it is a column on
the left (`PlayerDock.side`). The full player must come from the place of
the compact player, so the user sees where it comes from and where it goes
back.

## Feature

### Portrait
- The full player is a sheet that slides up from the mini player
  (`slideUpRoute`).
- A swipe up on the mini player opens it, and the sheet follows the finger.
- A swipe down on the sheet, or the back button, closes it.
- The artwork grows from 40 % to its full size while the sheet rises.
- "Up next" is a sheet that slides up too.

### Landscape
- A tap on the side player opens the full player as a sheet that slides in
  from the left edge (`slideInRoute`).
- A swipe to the right on the side player opens it too, and the sheet
  follows the finger (`DragToOpen`). Before the route opens, a preview
  draws the sheet (`slideInPreview`): a push cancels the drag. When the
  finger lets go, the route goes on from the same place.

| Release of the swipe on the side player | Result |
| --- | --- |
| Faster than 250 px/s to the right | The sheet opens |
| Faster than 250 px/s to the left | The sheet goes back |
| Slow, more than 40 % of the width | The sheet opens |
| Slow, less than 40 % of the width | The sheet goes back |

- The artwork does not grow: it slides in with the sheet. A scale from the
  top of the artwork, while the sheet comes from the left, looks like a zoom
  from the top-left corner.
- "Up next" is a sheet from the left too, with the same frame, above the
  full player. A swipe to the left closes it, back to the full player. On a
  queued episode, a swipe to either side removes this episode instead.
- The sheet has the frame of the bottom sheet, turned a quarter:
  - the rounded corners and the drag handle are on its right edge;
  - a gap of 24 px stays between the sheet and the right edge of the screen;
  - the screen under it is darker. A tap on that screen closes the sheet.
- The downloads screen opens the full player in the same way.
- A swipe to the left closes the sheet. The sheet follows the finger.

| Release of the swipe | Result |
| --- | --- |
| Faster than 700 px/s to the left | The sheet closes |
| Faster than 700 px/s to the right | The sheet comes back |
| Slow, less than half of the width | The sheet comes back |
| Slow, more than half of the width | The sheet closes |

- The seek bar keeps its horizontal swipes: a swipe on it seeks.
- The back button closes the sheet.
- The sheet closes when nothing is left to play, as the bottom sheet does.

### Both
- One theme (`sheetTheme`) gives the corners and the size of the handle to
  the two sheets. The barrier is the default of a bottom sheet route.
- The colours of the sheet and of the handle come from the colour scheme of
  the caller: the podcast colours of the mini player or of the side player.
- In landscape, the frame has the live colours of the podcast that plays.
  When the next episode is of another podcast, the frame changes with the
  player. The bottom sheet keeps the colours of its opening.
- Without animations (Android setting), the player opens at once.
- When the phone turns, the full player and "Up next" close, with the
  menus above them. The compact player moves to the other dock: a sheet
  from the bottom in landscape, or from the left in portrait, would come
  from a place where nothing is.

## Examples
- Good: the phone is on its side. The user taps the side player. The full
  player slides in from the left as a sheet, with its handle on the right. A
  swipe to the left closes it.
- Bad: the phone is on its side, and the full player slides up from the
  bottom. The side player is on the left, so the player comes from a place
  where nothing was.
- Bad: the phone is on its side, and the full player covers all the screen
  with square corners. It does not look like the sheet of the portrait mode.
- Bad: the phone is on its side. The full player comes from the left, and
  "Up next" comes from the bottom.
- Bad: the full player is open, and the user turns the phone upright. The
  sheet from the left stays, above the mini player at the bottom.
