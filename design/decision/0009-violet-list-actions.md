# 0009. The list actions in the violet of the app
- Date: 2026-12-16
- Status: accepted

## Context
[Decision 0008](0008-softer-delete-colors.md) gave "Clear" (queue) and
"Delete all" (Downloads) the color of the titles (`onSurface`). On the phone,
the user wants them in the violet of the app, as the section titles on their
line.

## Decision
This decision replaces the color of the list actions of decision 0008.

| Role | Before | Now |
|---|---|---|
| Action of a list ("Clear", "Delete all") | `TextLink(neutral: true)`, `onSurface` | `TextLink(brand: true)`, the violet of the app (`AppColors.brand`), underlined |

The violet is the one of the app, also on a page in the colors of a podcast,
as the queue. The swipe of decision 0008 stays: a grey area, a red icon.

## Other options
- `primary`: in the queue, it is the color of the podcast that plays, and
  the link then has another color than the title on its line.
- The color of the titles (decision 0008): the user wants the violet.

## Consequences
- An action on the line of a section title uses `brand: true`: the title and
  its action have one color.
