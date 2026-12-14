# Artworks
- Date: 2026-12-14
- Status: accepted

## Context
The artwork of a podcast comes from the web, from an image of its folder, or
from the tags of its files. Each origin had its own rules. A new image with the
same name kept the old colours, and sometimes the old image. `Artworks` gives
one rule to all.

## Feature

### One copy
- The app keeps a copy of each artwork, and shows only the copy. The database
  keeps the address of the image and its dominant colour, not the image.
- The first time an artwork shows, the app makes its copy.
- The copies are in the cache of the app: 300 at most, and 30 days without use.
  A copy that the system deleted is made again.
- The lock screen reads the image at its address (`https:` or `file:`). For an
  image of the podcasts folder it gets the copy, without the address: only the
  app can open this folder.

### Check
- The app asks the source if the image changed: the server with an `ETag`, or
  the size and the modification time of the file. `ArtworkSource` gives the
  same answers for all.
- It checks a copy that shows, when the copy is too old: 1 day online,
  10 seconds for a file.
- It checks the artwork of a podcast after each read of its feed or of its
  folder. A pull checks it whatever the age of the copy.
- When the source does not answer or the image is gone, the copy stays.

### A new image
- The new image replaces the copy, and shows in place of the old one.
- Its colour is read again. The old colour stays until then.
- The same bytes are the same image, also when the server sends them again.

## Examples
- Good: the user replaces `cover.jpg` in the folder and opens the page. The old
  image shows, then the new one with its colours, without a pull.
- Good: the phone is offline. The covers show.
- Bad: a widget reads an image at its address, not through `Artworks`. The image
  and its colours can then be different.
