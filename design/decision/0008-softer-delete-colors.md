# 0008. Softer colors for the actions that delete
- Date: 2026-12-16
- Status: accepted. [0009](0009-violet-list-actions.md) replaces the color of the list
  actions.

## Context
[Decision 0006](0006-design-system.md) made the actions that delete red:
"Clear" in the queue, "Delete all" in Downloads, and the area that a swipe
uncovers. On the phone, these links took the eye more than the titles, and
the red area of a swipe was too strong.

## Decision
This decision replaces the colors of these two roles of decision 0006.

| Role | Before | Now |
|---|---|---|
| Action of a list that deletes ("Clear", "Delete all") | `TextLink(destructive: true)`, red (`error`) | `TextLink(neutral: true)`, the color of the titles (`onSurface`), underlined |
| Area that a swipe uncovers | Red area (`errorContainer`) | Grey area (`surfaceContainerHighest`), red icon (`error`) |

The red stays on the icon of the swipe and on a download that failed: the
user still sees what the gesture does.

## Other options
- A paler red for the swipe area (`errorContainer` mixed with `surface`), or
  a red with transparency: still a big red area under the row.
- The color of the podcast for "Clear": a link that deletes looks then as
  "Hide played", which only filters.

## Consequences
- `TextLink` has no red variant. A new action that deletes uses
  `neutral: true`, and a dialog asks first when nothing can undo it.
- The other roles of decision 0006 stay.
