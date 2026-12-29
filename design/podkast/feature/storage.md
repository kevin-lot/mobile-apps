# Storage
- Date: 2026-12-29
- Status: accepted

## Context
Settings > Storage lists the downloads, to free up space: every file of the
folder that [the app can delete](downloads-in-folder.md#delete), and the running
and failed downloads.

## Feature
- The title of the list gives the number of episodes and the space that they
  take: "3 episodes · 120 MB on this phone". It is a `SectionHeading`, with
  "Delete all" as a violet `TextLink` (`brand`). It asks first.
- A file of the user is not in the list and not in the title.
- Each row is an `EpisodeRow`, with the `DownloadBadge` and the size or the
  progress.
- The order:
  - "Newest first", always at the opening: the running downloads, then the
    files by date of change;
  - "By podcast", with one button in the bar: the podcasts in the order of
    the library, and the newest first in each. No group title.
- A swipe to either side deletes the row, in any state. For a file, the message
  "Episode deleted" has "Undo".
- A long press starts the selection. The bar gives the count, "Delete" (after
  a confirmation) and an end button.
- A tap on a row does nothing, except in a selection, where it selects.

## Examples
- Good: the user opens Storage. The last download is at the top.
- Good: the user taps the sort button, then selects 4 episodes of one
  podcast and deletes them.
- Bad: Storage opens on "By podcast" because the user chose it last time.
