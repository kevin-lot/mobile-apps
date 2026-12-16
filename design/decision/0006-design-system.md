# 0006. Design system
- Date: 2026-12-15
- Status: accepted. [0008](0008-softer-delete-colors.md) replaces the colors of the
  actions that delete.

## Context
[Decision 0002](0002-one-design-for-the-apps.md) gives the apps one theme and
the same values: margins, bars, tooltips, settings. It does not give the role
of a text or of a control. Thus each screen of Podkast chose its own style:

- The section titles of Settings are violet. "Now playing" and "Up next" in the
  queue have the normal color, and in a bigger font. Downloads has no title.
- "Hide played" is an underlined link. "Clear" in the queue and "Delete all" in
  Downloads are buttons with no line. "Delete all" is in the top bar, far from
  the list that it deletes.
- A swipe removes an episode from the queue. Downloads has a trash button on
  each row.
- The row of the queue and the row of Downloads are two copies of one row.

## Decision
The apps have a design system: roles, and one component for each role. A
screen uses the component. It does not copy its style.
[design-system.md](../design-system.md) lists the roles and the components.

### Roles
| Role | Style |
|---|---|
| Section title | `titleSmall`, in the color of the app |
| Action of a section, on the line of its title | Underlined link, `labelLarge`, 48 dp high to touch |
| Action that deletes | The same link, red (`error`) |
| Remove a row of a list | Swipe to either side, no button; an action for a screen reader |

The color of the app stays on a page in the colors of a podcast: the theme
keeps it in `AppColors`.

### Place of the components
- A component of a role goes to `packages/shared_ui`: the two apps have one
  design (decision 0002).
- A component of the content of one app stays in this app, as a public widget,
  until the second app needs it ([decision 0001](0001-monorepo.md)).

## Other options
- Write the roles in the doc only, and keep the styles in each screen: the
  next screen copies a style again, and the screens drift apart.
- A catalog of the components (Widgetbook): one more app to keep up for two
  small apps. The tests of the components and the doc are enough.
- The color of the podcast for the section titles in the queue: each page then
  has its own color for one role.

## Consequences
- `SettingsSection` becomes `SectionHeading`, with an action: Settings, the
  queue, Downloads and Find podcasts use it.
- `TextLink` is the underlined link: "Hide played", "Show played", "Clear",
  "Delete all".
- A new role, or a new component of a role, goes first in
  [design-system.md](../design-system.md), then in the code.
- A screen does not set the color, the font or the line of a text that has a
  role: the component does.
