# Categories
- Date: 2026-12-27
- Status: accepted

## Context
All the podcasts were in one grid. With many podcasts, the user wants to put
them in groups, and to see at once which group has new episodes.

## Feature

### The rows
- The first screen has one row for each category: its name, then its podcasts,
  that scroll to the side.
- A space of 8 separates two categories: a name is nearer to its podcasts than
  to the ones above it.
- The podcasts with no category are in the same row, "No category", always the
  last one. With no category at all, it is the only row.
- A part of the next tile always shows, and the row fades at each edge that
  hides podcasts: the user sees that it scrolls.
- At the right of the name: how many episodes are in progress and new in the
  category, with the same symbols as on a podcast. The number is the full one:
  a podcast shows 9+ from 10. Nothing for zero.
- The words ("3 in progress", "5 new") are only for a screen reader, for a
  category and for a podcast. The tooltip of a podcast is its title.

### Move with a finger
A long press lifts a podcast, or a category by its name. During the drag, a
zone takes the place of the player at the bottom.

| What the finger lifts | Where it drops it | Result |
|---|---|---|
| Podcast | A row | Its place in this category |
| Podcast | The zone "new category" | A new category, the last one, and its name to type |
| Category | Over another one | Its place in the list |
| Category | The zone "delete the category" | A question, then the category goes; its podcasts have no category |
| Either | Out of the rows | Nothing |

- Near an edge, the list or the row scrolls.
- A tap on a name changes it. An empty name keeps the old one. A name has 30
  characters at most, and two categories can have the same one.
- A category that loses its last podcast goes away, also after an unsubscribe.
- A screen reader has an action for each of these moves.

### The lines
Settings > On this phone > "Lines for each category": 1 (the default) or 2, for
all the rows.

- With 2 lines, the podcasts go down, then to the right: the first ones show
  with no scroll. The two lines scroll together.
- A category that fits on one line has one line.
- During a drag, the number of lines does not change: the rows must not move
  under the finger.

### The data
- `Categories` in the database (id, name, place), and `LibraryOrder.categoryId`,
  null for no category. A podcast has one category at most.
- A category whose podcasts are not there (a folder that is gone) does not show,
  and comes back with them.
- The backup has the categories and the number of lines. The OPML export has
  only the order: [library-order.md](library-order.md).

## Examples
- Good: the user drags "Dart Weekly" to the zone and types "Tech". Then they
  drop two other podcasts in this row.
- Good: the user deletes "Tech". Its three podcasts are in "No category", and
  the user is still subscribed.
- Bad: a new podcast goes in a category that the user did not choose.
