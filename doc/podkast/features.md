# Features of Podkast

What the podcast app does, screen by screen.

## Find podcasts

- Search with [Podcast Index](https://podcastindex.org) and Apple's
  [iTunes Search API](https://performance-partners.apple.com/search-api)
  (French catalog). Trending shows come from Podcast Index.
- Podcast Index needs your own free key: enter it in the settings. Without
  it, search uses Apple only, and a card in Trending asks for the key.
- Results from both are merged: titles with the typed text first, Apple's
  results first in each group. A show found by both is listed once.
- Each result shows its episode count, last episode date and feed host, and
  which directory found it. Exact copies of a feed are listed once.
- Search starts 700 ms after the last key, with 3 letters or more. The last
  word can be half typed. Answers are cached for 10 minutes.

## Podcasts

- The subscriptions and the shows of the podcasts folder, in rows that scroll to
  the side: one row for each category, then the podcasts with no category.
- Touch and hold a podcast to see its title and lift it. Drag it to its new
  place, in its row or in another one. Drop it on "new category" at the bottom
  to make a category, then type its name.
- Touch and hold the name of a category to move it. Drop it on "delete the
  category" at the bottom to delete it: its podcasts stay. Tap the name to
  change it. A category with no podcast goes away.
- At the right of the name: the episodes in progress and the new ones of the
  category.
- A new podcast goes at the end, with no category. Under each tile: episodes in
  progress and episodes left.
  A badge counts the new episodes: those that came since the podcast's page
  was last open, not started. A folder mark shows the podcasts of the
  podcasts folder of the phone.
- "Latest episodes" (top bar): the 100 latest episodes of all
  subscriptions, newest first.
- A podcast's colours come from its cover.
- The page of a podcast shows its episodes at once from the database, then
  reads the feed again in the background. Offline, an "Offline" banner shows.
- When an episode of the podcast is in the player, the page opens on it. It
  stays at the top when this episode is hidden, or already on the screen.
- Under the header: the feed server and the audio server (the one that keeps
  the files), past tracking redirects such as Podtrac.
- A listening summary: played / total, time left, episodes offline,
  publishing rhythm. The Apple rating, read from the Apple Podcasts page.
- "Hide played" hides the played episodes, for every podcast. It is always
  there, greyed while no episode of the podcast is played. A podcast opened
  from "Find podcasts" plays nothing: there, the button shows only with
  played episodes.
- A podcast opened from "Find podcasts" is read only: no play, queue or
  download.
- The page of a podcast becomes read only too when you unsubscribe on it. A new
  subscription gives the actions back.

## Episodes

- A tap on an episode plays it, and a second tap pauses it, as its button does.
- Long press to select episodes. A long press during a selection selects
  every episode from the one touched last. Then download, delete from the
  phone, mark as played or unplayed. Above 9 episodes, the app asks first.
  Delete does not ask: "Undo" brings all the episodes back. It is the same on
  the page of a podcast, in "Latest episodes" and in Storage.
- Downloads go to the podcasts folder, 3 at a time:
  `<podcast>/<yyyy-mm-dd> - <title>.<ext>`, with its cover. Without a
  folder, the app asks for one first. It checks free space first. They go
  on with the screen off: a "Downloading" notification shows while they run.
  A download cut by the end of the app starts again at the next start.
- The first download of a podcast writes `.podkast.json` in its folder:
  the address of its feed. While you are subscribed, the podcast and its
  folder are one tile, with the folder mark. Rename the folder as you like:
  the link stays. The page of a folder with no subscription has a button to
  subscribe again.
- Unsubscribe asks whether to keep the downloads. "Delete" deletes them. With
  "Keep", they become your own files, in a tile of their own: Podkast deletes
  them only if you subscribe again.
- "Delete from phone", in the menu of an episode, deletes its file in the
  folder. "Undo" shows for some seconds. Podkast deletes only the episodes that
  it downloaded, of the podcasts that you follow. It never deletes the other files, such as those that you
  put in the folder: use the Files app for them. Do not give your own file the
  exact name of an episode: Podkast then takes it for this episode.
- A file of the folder that is no episode of the feed (renamed, or gone from
  the feed) shows at the end of the page, under "Other files on this phone".
- The queue ("Up next"): play next, touch and hold a row to move it, remove it
  with a swipe to the left or to the right. The playing episode is above it,
  also when the queue is empty. When an episode ends, the next one starts, also
  with the screen off. In the last 10 minutes of an episode, the next one is
  fetched (unless downloaded): it starts without the network. Only the playing
  and the next episode are kept in the app's cache.

## Player

- Mini player at the bottom, full player as a sheet (tap or drag the mini
  player up).
- In the mini, side and full players, an outline around the artwork fills
  clockwise from the top as the episode plays, also on a Cast speaker.
- With the phone on its side, the player is a column on the left. Its thin
  progress bar runs down its right edge, the full height of the screen.
- In the full player, the same space separates the titles, the chapter, the
  seek bar with its times, and the buttons.
- The buttons under the seek bar keep a space between them. Their
  animations stay in the shape that shows under the finger.
- Speed (0.8 to 1.3×) and a volume boost (+5, +10, +15 dB) are kept
  for each podcast.
- Sleep timer: 5, 10, 15 minutes, or the end of the episode, also on a Cast
  speaker.
- Chapters: the full player shows the title of the chapter that plays,
  over the seek bar. Tap it for the list of chapters, and tap a chapter to
  play from its start, also on a Cast speaker. Chapters come from the
  feed (Podcasting 2.0 chapters file, Podlove Simple Chapters) or from
  the MP3 file (ID3 chapters), for downloaded and local episodes.
- Google Cast: plays the episode on a speaker, from the same
  position. Progress and the queue carry on while casting.
- Progress is saved every 5 seconds and on pause. Episodes resume where you
  stopped. The last 50 000 episodes keep their progress.

## Motion

- The artwork of a podcast flies from its tile in the list to the top of
  its page, and back.
- Drag the mini player up: the full player follows the finger, its
  artwork growing under the handle. Let go past 40 % of the screen, or
  flick, and it opens; if not, it goes back down.
- The colours of a podcast fade in when its page opens, and from one
  podcast to the next in the player.
- When a screen opens, the podcasts and the episodes come in one
  after the other (the first ten). Later ones, and those scrolled to, show
  at once.
- In "Up next", an episode added unfolds into its place; one removed folds
  away. A long press lifts an episode to move it: the phone vibrates, and the
  row changes its color.
- A long press on an episode: the selection bar comes down over the bar of
  the page, and each check pops in.
- The rings of progress (listening, downloading) glide to their new value.
  At the end of a download, the ring gives way to a check that pops in.
- In the full player, the artwork is a little smaller in pause and springs
  back when it plays. The thumb of the seek bar glides on ±10 s, and the
  play/pause button does not move.
- The chapter line unfolds over the seek bar when the chapters come. At
  each new chapter, its title rises into place as the old one fades.
- Between screens, the new one fades in from the right (Android 14's
  transition). The back gesture of Android shows the screen below as you
  swipe.
- The Podkast icon, in a disc that it fills, shows each wait: a pull brings it
  down, and it turns while the app reads the feeds. On the page of a podcast,
  its artwork takes the place of the icon.
- A long press on a button shows its name above the finger, so the thumb
  does not hide it. Near the top of the screen, the name goes below.
- With the Android setting "Remove animations", nothing moves: each screen
  shows its end state at once.

## Settings

- Tips: the gestures that no button shows, such as the selection of many
  episodes. One page for each view, with an animation: swipe to see the next one.
- Lines for each category: one or two lines of podcasts. The two lines scroll
  together, and a category that fits on one line has one.
- Backup and restore: one page explains the backup, writes it as one
  file in `Download/`, and restores one. The backup keeps the
  subscriptions, the feeds, the progress, the queue and the choices. It
  does not keep the audio files or the Podcast Index key. A restore
  replaces all the data on this phone. Podkast closes: open it again to
  finish. A backup from a newer Podkast is refused. When the podcasts
  folder of the backup does not exist on this phone, the folder of this
  phone stays.
- Storage: the downloads that Podkast can delete, with the space used. The newest first at each opening; a button sorts them by
  podcast. Swipe to delete one, or long press to select many, then Delete.
  "Undo" brings them back.
  Your own files are not in this list.
- The Podcast Index key and secret (free at
  <https://api.podcastindex.org/signup>): a page tells what they give and how to
  get them, with a link to the website. To change them, remove the old ones
  first. They stay on the device,
  encrypted with a key of the Android Keystore, and are not in the app: anyone with the APK could read them there.
- Import and export subscriptions:
  - Share podcasts with a friend who has Podkast: choose them, copy the
    link and send it. The link has the titles and the addresses of the
    feeds, and nothing else. Private and paid podcasts are not in it.
  - Tap a link, or paste it, to see its podcasts. Choose the ones to add;
    the ones of your library are apart.
  - Import an OPML file of any podcast app: it adds podcasts and removes
    none. Or choose podcasts and export them to `Download/`.
- The podcasts folder: a page tells what it is for. Choose the folder there, or
  stop using it.
- Language: English or French. Podkast follows the language of the phone; choose
  another one here, or in the settings of Android.
- The sources of the data: Podcast Index, Apple Podcasts, and the servers of
  each podcast.

When the folder or its access is gone, a card opens the page of the folder.
When the key is missing, a card opens the page of the key. This card is in Find
podcasts only: the key is for the search and for Trending.

## Local podcasts

Podkast also plays audio files on the device (MP3, M4A, AAC, Ogg, Opus,
FLAC, WAV).

- Folder: choose it in the settings, for example `Podcasts/`. This choice gives
  Podkast access to this folder only, and it needs no other permission.
- "Stop using this folder" gives the access back. Your files stay on the
  phone, and Podkast keeps your progress.
- Each subfolder is a podcast. Files in the root are "Local files".
- Title, artist and cover come from the tags, or from the file name. A
  `cover.jpg` (or `folder`, `artwork`, `front`) in the folder is the show
  cover.
- MP3 durations are read from the frame headers, like ffprobe.
- The folder is scanned at start, on return to the app and on a pull. Only
  new or changed files are read again. A deleted file loses its progress
  and leaves the queue.

Copy files with USB ("File transfer"),
`adb push ~/Podcasts/. /sdcard/Podcasts/`,
[LocalSend](https://localsend.org) or [Syncthing](https://syncthing.net).
