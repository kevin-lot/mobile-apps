# Import and export of the subscriptions
- Date: 2026-12-26
- Status: accepted

## Context
A user wants to give podcasts to a friend, or to change apps. A
[backup](backup.md) is not for that: it has all the data of the user, and only
Podkast can read it. Every podcast app reads OPML, but a file is slow to send
and to open for a friend. A link is faster.

## Feature
Settings > Your data has the line "Import and export subscriptions". It opens
an `ActionsPage` with two sections, "With a link" and "With a file".

### The choice of the podcasts
One page, `PodcastChoicePage`, for the link, the file and the import of a link:

- all the podcasts are chosen at first, in the
  [order of the library](library-order.md) or of the link;
- "Select none" and "Select all" change them all;
- the podcasts that the user cannot choose are in a section below;
- with no podcast chosen, the button is off.

### Share with a link
- "Choose podcasts" opens the choice. "Copy the link" copies a message: the
  link, then the steps for a messaging app that shows the link as a text.
- The link has only the titles and the feeds of the podcasts. No server has it.
- A link has only public podcasts: the address of a private or paid podcast
  often has the code of its listener. A podcast is public when it comes from a
  directory, or when Podcast Index lists its feed. The others are under "Not in
  the link", also when the app cannot check them.
- An address with a name and a password is private. The app does not send it to
  Podcast Index.

### Open a link
- A tap on the link opens Podkast on "Add podcasts". If not, "Paste the link"
  finds the link in the message of the clipboard.
- The podcasts of the library are apart, whatever the scheme or the slash at
  the end of their address. The new ones show the server of their feed.
- The app adds nothing before "Add". Then it reads the new feeds.
- A link that is damaged, very long, or from a newer Podkast gives a message.

### The link
`podkast://import/<format>/<data>`, and `podkast-dev://` for Podkast Dev. Each
app can paste the links of the other one.

- `<format>` is 1. A change that an older app cannot read increases it.
- `<data>` is a JSON list of `[title, feed]`, compressed with zlib, in
  base64url without `=`.
- `LinkActivity` receives the link, then shows the app. `MainActivity` cannot
  receive it: in the task of a messaging app, a second one would take the
  Flutter engine of the first one. The app takes the link at its start and at
  each return.
- An `https` link would be easier to tap, but it needs a site and a domain. The
  user chose to do without for now (2026-12-26).

### With a file
- "Choose a file" imports an OPML file. It adds the new podcasts and removes
  none. A message gives the number of podcasts added, and of those already in
  the library.
- "Export" opens the choice, with the private podcasts too: the file is for the
  user. "Export now" writes the file in `Download/`. A message gives the folder
  and the name of the file.

## Examples
- Good: the user keeps 3 podcasts of 20, copies the link and sends it. The
  friend taps it, and adds 2 of them.
- Good: the messaging app shows the link as a text. The friend copies the
  message, then taps "Paste the link".
- Good: a feed of Patreon, imported from an OPML file, is under "Not in the
  link".
- Bad: a link that adds podcasts with no question.
