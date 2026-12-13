# Device folder
- Date: 2026-12-07
- Status: accepted

## Context
The user keeps audio files in a folder of the phone. The app shows them as
podcasts, in the same screens as the online podcasts. `LocalLibrary` and
`LocalScanner` do this.

## Feature

### Storage
- The podcasts of the folder are stored like online feeds: `Podcasts` and
  `Episodes` rows under `file:` feed URLs.
- `LocalFiles` keeps what each scan read.
- A local show opens in the same podcast screen as an online show.

### Scan
- The stored shows show at once. Then the app scans the folder.
- The app scans at start, on each return to the app, and on a pull. It
  scans the folder of a show when its page opens.
- A scan reads only new or changed files: another size or another
  modification time.
- A scan writes only when something changed.
- A file gone from the folder is deleted, with its progress and its place
  in the queue.
- A missing folder changes nothing: the app reports it, and the rows stay.
  Causes: a card is removed, or the permission is taken back.
- Another folder forgets the rows of the old folder, but not their
  progress. Back to the old folder, the episodes resume where they were.

### Layout
- Each subfolder of the root is one show, nested folders included.
- Files directly in the root make one show: `looseFilesTitle`.
- The title of a show is the name of its folder. Its author is the most
  common artist of its files.
- The title, the artist and the duration of an episode come from the tags.
  Without a title in the tags, the title is the name of the file. A file named
  `<yyyy-mm-dd> - <title>` gives its date and its title.
- The duration of an MP3 file comes from its frames: see
  [MP3 duration](mp3-duration.md).
- The cover of a show is the first of these: an image of its folder (`cover`,
  `folder`, `artwork` or `front`), the cover that a
  [save](save-to-device.md) kept in the app, the cover in the tags.

## Examples
- Good: the user removes the SD card. The shows stay, and the app tells
  that the folder is missing.
- Good: the user chooses another folder, then the old folder again. The
  episodes resume at their old progress.
- Bad: each return to the app reads all the files again, and the scan
  takes many seconds.
