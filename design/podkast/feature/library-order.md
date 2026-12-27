# Library order
- Date: 2026-12-16
- Status: accepted

## Context
The grid of the podcasts was sorted by title. The user wants the podcasts in
the order that they like: the ones they listen to most at the top.

## Feature

### Move a podcast
- A long press on a tile shows its title (the tooltip, as before) and lifts
  the tile under the finger.
- While the finger moves, the other tiles shift to give the place. Near an
  edge, the row or the list scrolls. The rows and their categories:
  [categories.md](categories.md).
- When the finger lifts, the tile stays at its new place, and the order is
  saved at once. A drop at the same place, or out of the rows, moves nothing.
- A screen reader gives each tile the actions "Move left" and "Move right".

### The order
- One order for the subscriptions and the shows of the podcasts folder:
  `LibraryOrder` in the database (feed URL, place). A folder show has the URL
  of its folder.
- The order goes from the first category to the podcasts with no category.
- A new subscription or a new folder show goes at the end, with no category.
- An unsubscribe takes the place away: a new subscribe puts the podcast at
  the end.
- A podcast that is not shown (a folder that is gone) keeps its place.
- A podcast without a place (none is expected) comes after the others, by
  title.
- The OPML export writes the subscriptions in this order. The import
  subscribes in the order of the file, thus at the end, in that order.
- The upgrade to the schema 12 gives each podcast its place by title: the
  grid does not change on the day of the upgrade.

| Event | Place |
|---|---|
| Subscribe | The end |
| New folder show | The end |
| Drag a tile | Where the finger lifts |
| Unsubscribe | None |

## Examples
- Good: the user drags "Dart Weekly" from the 8th place to the first. The
  next start shows it first.
- Good: the user subscribes to a new podcast. It shows at the end, not at its
  title.
- Bad: a long press opens a menu, or only shows the title: the user cannot
  move the tile.
