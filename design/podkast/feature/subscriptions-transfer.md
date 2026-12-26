# Import and export of the subscriptions
- Date: 2026-12-26
- Status: accepted

## Context
Every podcast app reads and writes OPML, but few users know the word. The page
explains it. It also tells the difference with a [backup](backup.md), which
only Podkast can read.

## Feature
- Settings > Your data has the line "Import and export subscriptions". It opens
  a page, a `FileActionsPage`.
- The page tells what an OPML file is for, what is in it, and what is not.
- "Choose a file" imports an OPML file. It adds the new podcasts and removes
  none. A message gives the number of podcasts added, and of those already in
  the library.
- "Export now" writes the subscriptions in `Download/`, in the
  [order of the library](library-order.md). A message gives the folder and the
  name of the file. With no subscriptions, it writes no file and says so.

## Examples
- Good: the user comes from another app, exports its OPML file there, then
  taps "Choose a file".
- Good: the file has 10 podcasts, and 4 are in the library: "6 podcasts added,
  4 already subscribed."
- Bad: the user exports the subscriptions to keep the progress. The page says
  that the progress is not in the file.
