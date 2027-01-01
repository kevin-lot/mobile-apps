# Tips
- Date: 2027-01-01
- Status: accepted

## Context
Podkast has gestures that no button shows, for example the long press that
selects all the episodes up to another one. A user finds them only by chance.

## Feature
Settings > Tips opens a page with one view of the app at a time. A swipe to the
side shows the next one. There is no onboarding: the app never opens this page.

| Tip | Gestures, in the order of its animation |
|---|---|
| Podcasts | A long press moves a podcast, makes a category, moves a category |
| Podcasts · Page of a podcast | A pull refreshes: the two views are side by side |
| Page of a podcast · Latest episodes | A long press selects, a tap selects one more, a second long press selects the range |
| Storage | The same selection (a long press, a tap, a second long press), the bin, "Undo", then a swipe that deletes |
| Up next | A long press moves an episode, a swipe removes it |
| Everywhere | A long press on a button shows its name |

- The title is the name of the view: the user learns where a gesture works. Two
  views with the same rows and the same gestures share one tip.
- The user looks and hardly reads: one or two very short sentences, and nothing
  to touch in the picture.
- Only the gestures that no button shows. What a button shows needs no tip.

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
- Good: the user opens Tips, sees the finger select three downloads in Storage,
  and does the same there.
- Bad: one tip for the selection, with a list of its places in the text: the
  user does not read it, and does not find the selection in Storage.
- Bad: the page opens at the first start, before the user has a podcast.
