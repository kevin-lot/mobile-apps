# 0015. One design for the apps
- Date: 2027-01-01
- Status: accepted

## Context
Podkast and Meteok have the same user. Each app had its own theme, and they
drifted apart. The tooltips of Podkast go above the finger. The ones of
Meteok were under it, and the ones of its bar at the bottom were higher
than in Podkast. This bar had 80 pixels, and the mini player of Podkast 82.
The title, the margins and the settings were different too.

This decision replaces decision 0002. There, the logo of the bar at the top
opened the settings. Nothing showed that the logo is a button.

## Decision
The apps have one design. Only the logo, the seed of the colors and the
content are different.

The common parts are in `packages/shared_ui`:

| Part | File | Value |
|---|---|---|
| Theme: colors from a seed, tooltips, sheets, transitions | `app_theme.dart` | `appTheme` |
| Tooltip | `app_theme.dart` | Above the finger, 32 pixels from the center of the button |
| Bar at the bottom: mini player, views | `layout.dart` | `bottomBarHeight`, 82 pixels |
| Margin of a screen | `layout.dart` | `screenMargin`, 16 pixels |
| Landscape | `layout.dart` | `isLandscape` |
| Bar at the top: the logo, the title if there is one, the actions, then the button of the settings | `home_bar.dart` | `homeBar`, lower in landscape |
| Settings: the sections, then the name and the version | `settings.dart` | `SettingsPage`, `SettingsSection` |
| Pull to refresh | `spinning_refresh.dart` | `SpinningRefresh` |

The logo is only a picture: one button opens the settings. Podkast has no title
and no number of podcasts in this bar: the list under it shows the podcasts.

## Other options
- The logo and the button both open the settings: two ways for one action, and
  one of them is hidden.
- Copy the values of Podkast into Meteok: the next change of one app makes
  them different again.
- One color for the two apps: the color tells which app is open.

## Consequences
- A common value of the design (height, margin, position, shape) has one
  place: `shared_ui`. An app does not write its own.
- A widget that the two apps show goes to `shared_ui`, with its test.
- `NavigationDestination` puts its tooltip at a fixed place. Meteok puts
  the tooltip of the theme around it.
- A change of `shared_ui` changes the two apps: look at both.
