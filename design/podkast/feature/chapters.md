# Chapters
- Date: 2026-12-07
- Status: accepted

## Context
An episode can have chapters from three sources. The sources do not always
match the file that plays. `PlayerChapters` chooses the best source.
[Decision 0002](../decision/0002-chapters.md) gives the reasons.

## Feature

### Order of the sources
When the player loads an episode, the first source that gives chapters
wins:

1. The ID3 `CHAP` frames of the file that plays: a downloaded episode or a
   local file. They match this exact file, also when the server inserts
   ads of a different length into each download.
2. The Podcasting 2.0 chapters file (`<podcast:chapters>`, JSON).
3. The Podlove Simple Chapters of the feed (`<psc:chapters>`).

| Episode | Sources |
| --- | --- |
| Streamed | 2, then 3 |
| Downloaded, on the phone | 1, then 2, then 3 |
| Downloaded, on a Cast speaker | 2, then 3: the speaker streams the file of the server, which can have other ads |
| Local file | 1 only |

A new source goes into `PlayerChapters.load`, at its place in this order.

### Chapters file
- The app downloads the chapters file when the episode plays, not when it
  reads the feed.
- Its chapters stay in `Episodes.fetchedChapters`: the app downloads the
  file once.
- A failed download or an empty file is not kept. The next play tries
  again.
- When the feed gives another chapters file URL, the kept chapters go.
- The URL must be `http` or `https`, and the file is 1 MB at most.

### Reading the chapters
- A read of the feed compares the chapters too: a change of them alone
  updates the episode.
- A read of the feed that changes the chapters of the episode in the
  player shows the new chapters at once.
- The app reads the ID3 tag in one buffer, and parses it off the UI
  isolate.
- Some writers put plain frame sizes in an ID3v2.4 tag, not syncsafe
  sizes. The size that ends on a frame boundary wins.
- A chapter with `"toc": false` only changes the image. It does not show.
- With a top-level ID3 `CTOC` frame, only the chapters that it lists show,
  also through nested tables.
- Chapters without a title do not show. Two chapters at the same start
  show as one.

## Examples
- Good: a downloaded episode has `CHAP` frames and a chapters file. The
  chapters of the `CHAP` frames show, because they match the ads of this
  download.
- Good: the chapters file fails to download. No chapters are kept, and the
  next play downloads the file again.
- Bad: on a Cast speaker, the chapters of the downloaded file show. The
  speaker plays the file of the server, so the chapters start at the wrong
  times.
