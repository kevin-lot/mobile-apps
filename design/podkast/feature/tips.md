# Tips
- Date: 2026-12-31
- Status: accepted

## Context
Podkast has gestures that no button shows, for example the long press that
selects all the episodes up to another one. A user finds them only by chance.

## Feature
Settings > Tips opens a page with one gesture at a time. A swipe to the side
shows the next one. There is no onboarding: the app never opens this page.

| Tip | Gesture |
|---|---|
| Select episodes | A long press, then a tap on each other one |
| Select a range of episodes | Two long presses select all between them |
| Arrange your podcasts | A long press, then a drag to another place |
| Make a category | A drag to the zone at the bottom, then a name |
| Move a category | A long press on its name, then a drag |
| Organize the queue | A long press moves an episode, a swipe removes it |
| Refresh the new episodes | A pull |
| Delete downloads | A swipe; "Undo" brings the episode back |
| Read the name of a button | A long press |

### The animations
- Each tip has an animation that starts again at its end, with a finger. A ring
  fills around the finger during a long press.
- The animations are widgets, not GIF files: they follow the language and the
  theme, and they stay sharp.
- They show the widgets of the app (`EpisodeTile`, `EpisodeRow`, `SelectionBar`,
  `DropZone`) with samples that are in no library. A new style of a widget
  changes its tip too.
- They do not run the gestures of the app: those act on the real library. When a
  gesture changes, change its tip.
- A touch on an animation does nothing. A screen reader reads only the title and
  the text.
- With the Android setting "Remove animations", each tip is one picture: the
  moment that shows the most.

`TipsPage` is in `packages/shared_ui`, for the two apps. The tips of Podkast are
in `apps/podkast/lib/src/ui/tips/`.

## Examples
- Good: the user opens Tips, sees the finger hold two episodes, and selects ten
  episodes in two presses.
- Bad: the page opens at the first start, before the user has a podcast.
