# Selection
- Date: 2027-01-01
- Status: accepted

## Context
The lists of episodes did not select in the same way: Storage had "Delete all"
and no range, and "Latest episodes" had no selection. The user had to learn each
list.

## Feature
Podkast has two types of lists. In each type, a long press does the same.

| Type | Lists | Long press | Swipe |
|---|---|---|---|
| Selection | The page of a podcast, "Latest episodes", [Storage](storage.md) | Starts the selection | Storage only: deletes one episode |
| Order | "Up next" | Lifts the row to move it | Removes the row |

### Select
- The first long press selects its row, and the selection bar replaces the title
  bar. Each row shows a round mark on the left.
- A tap selects a row, or not any more.
- A long press in a selection selects all the rows from the one touched last.
- The cross, Back, or no selected row ends the selection. An action ends it too.
- A row that leaves the list, for example hidden as played, leaves the selection.

`SelectionScaffold` is the only code of this behaviour. A new list with a
selection uses it.

### Actions
| List | Actions |
|---|---|
| The page of a podcast, "Latest episodes" | Download, delete from the phone, mark as played, mark as unplayed |
| Storage | Delete from the phone |

- Above 9 episodes, the app asks first, but not for a delete: it has
  [an undo](downloads-in-folder.md#episodes).

### Order
- When the finger lifts a row, the phone vibrates and the row takes another
  color: see `OrderedList` in the [design system](../../design-system.md).
- "Up next" keeps "Clear", because it has no selection.

## Examples
- Good: the user opens Storage, holds the first episode, then the last one, and
  deletes them all. "Undo" brings them all back.
- Bad: a new list has its own "Delete all" and no selection.
