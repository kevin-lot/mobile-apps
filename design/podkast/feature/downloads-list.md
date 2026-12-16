# Downloads list
- Date: 2026-12-15
- Status: replaced by [storage](storage.md)

## Context
Settings > Downloads lists the downloaded episodes, to free up space. A tap
on a row played the episode, and a trash button on each row deleted it. No
other list of episodes from search plays on a tap, and the queue removes a
row with a swipe. The design system gives one way for each role
([design-system.md](../../design-system.md)).

## Feature
- The title of the list gives the number of episodes and the space that they
  take: "3 episodes · 120 MB on this device". It is a `SectionHeading`.
- "Delete all" is on the line of this title, as a violet `TextLink` (`brand`). It asks
  first.
- Each row is an `EpisodeRow`: the strip and the colors of its podcast, its
  cover and its titles. Under the title: the `DownloadBadge`, the podcast, and
  the size or the progress.

| State | Badge | Detail |
|---|---|---|
| Done | Check | The size of the file |
| Running | Progress ring | "Downloading · 42 %" |
| Failed | Red icon | "Download failed" |

- A tap on a row does nothing. The list does not play.
- A swipe to either side removes the row, in any state. A running download
  stops, then its file is deleted. No trash button.
- To retry a failed download: the menu of the episode, on the page of its
  podcast.

## Examples
- Good: the user swipes a running download. The transfer stops, the row folds
  away, and the partial file is deleted.
- Good: the user taps a downloaded episode. Nothing plays.
- Bad: a tap on a row starts the episode, while the user only wanted to free
  up space.
