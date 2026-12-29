# Database schema history of Podkast

What each version of the database (`AppDatabase.schemaVersion`) added.
[Development](development.md) tells how to change the schema.

- 3: the oldest version still installed on the phone.
- 4: the cache of Apple ratings.
- 5: feeds as `Podcasts` and `Episodes` rows, not XML
  (`FeedCacheImporter`); `TrendingPodcasts`.
- 6: the podcasts of the device folder as rows too (`file:` feed URLs),
  with `LocalFiles`.
- 7: the queue, the player's episode and downloads point at `Episodes`
  rows (`episode_key`), not JSON copies.
- 8: `Podcasts.seenAt`, for new episodes.
- 9: `Subscriptions` read their podcast from its `Podcasts` row, not a
  JSON copy.
- 10: `CoverColors`.
- 11: the chapters of `Episodes`: `chapters` (Podlove), `chaptersUrl`
  and `fetchedChapters` (Podcasting 2.0). The upgrade forgets the HTTP
  validators of each feed: the next read gets the whole feed, with its
  chapters, not a 304.
- 12: `LibraryOrder`, the place of each podcast in the grid of the library.
  The upgrade gives the subscriptions and the folder shows their place by
  title, the order before.
- 13: `FolderLinks`, the folders of the podcasts folder that name their feed
  in `.podkast.json`. The `downloads` rows are only the running and failed
  downloads.
- 14: `Categories`, and `LibraryOrder.categoryId`. After the upgrade, no podcast
  has a category.
- 15: `DownloadedFiles`, the files that the app downloaded into the podcasts
  folder. Empty after the upgrade: the names in the feeds tell the downloads.
