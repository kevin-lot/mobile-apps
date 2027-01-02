# Saved places
- Date: 2026-12-21
- Status: accepted

## Context
The app showed the weather only where the phone is. The user also wants the
weather of other places, for example home or work, before going there. The
saved places are also the first part of the widget and of the alerts of the
[roadmap](../roadmap.md).

## Feature

### The menu of the places
- A tap on the place line, at the top of each view, opens a menu. The name
  has a small arrow and the tooltip "Change the place".
- The menu has, in this order:
  - "Here": the place of the phone, as before;
  - the saved places, in the order of the user;
  - "Add a place".
- A check mark shows the place of the forecasts.
- The six views follow the chosen place. The page of the menu waits as after
  a pull: gray graph, wave on the map, logo at the top
  ([loaders](rain-next-hour.md#loaders)). The maps move to the new place.
- When the forecast of the new place fails, its problem shows with the line of
  the place, and not the forecast of the old place.
- The app always opens on "Here". The chosen place is not kept.
- When the town of "Here" has no name (outside France, or no answer of
  geo.api.gouv.fr), the line shows "Here": the menu stays open to the user.

### A saved place
- The user finds a town by its name: geo.api.gouv.fr gives the towns of
  France that have the name, the largest first, 10 at most. Two letters at
  least, and a pause of 300 ms after the last one: one request for a word
  ([the typing](../../development.md#the-search-while-the-user-types)).
- A town shows its department, for the towns with the same name.
- The place is the middle of the town. A town saved two times is one place.
- A new place is saved, then chosen.
- The name of the place is the name of the town. The user can rename it, for
  example "Home". An empty name is the name of the town again.
- A saved place needs no location: the app does not ask the phone for its
  position, and the permission can be refused.
- With no location (off, refused, or no position in time), a card offers
  "Choose a place": with no forecast, there is no place line to tap.

### The settings
- The section "Places" has the line "Saved places", with the number of
  places.
- Its screen lists the places, with the gestures of the queue of Podkast
  (`OrderedList`): a long press moves a place, and a swipe to either side
  removes it, with no question.
- The button with a pencil renames the place. A tap on the row does nothing.
- It does not add a place: only the menu of the places does. With no saved
  place, a text tells where the menu is.
- When the chosen place is removed, the forecasts go back to "Here".

### Storage
- The places stay on the device, in the private storage of the app, with
  `shared_preferences`. A storage that the app cannot read gives no place: the
  app starts, and the user saves them again.
- The places are private: never in a log or an error.

## Examples
- Good: the user saves "Bordeaux", renames it "Home", then opens the menu at
  work and taps "Home": the six views show the rain and the temperature of
  Bordeaux, with no question of location.
- Good: the location is refused. The card "Choose a place" opens the menu,
  and "Home" shows its forecast.
- Bad: the user saved "Home" yesterday and opens the app today: the app shows
  "Here", not "Home". This is the expected behaviour: the app always opens on
  the place of the phone.
