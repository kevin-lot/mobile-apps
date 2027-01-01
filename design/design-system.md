# Design system

The roles of the texts and controls of the apps, and the component of each
role. The rules: [decision 0006](decision/0006-design-system.md). The common
values (margins, bars, tooltips): [decision 0015](decision/0015-one-design-for-the-apps.md).

## Roles

| Role | Component | Style |
|---|---|---|
| Section title | `SectionHeading` | `titleSmall`, color of the app |
| Action of a section | `SectionHeading.action`, a `TextLink` | Underlined `labelLarge`, at the right of the title; a touch target of 48 dp |
| Action of a list ("Clear") | `TextLink(brand: true)` | Underlined, in the violet of the app (`AppColors.brand`), as its title |
| Action that is off | `TextLink(onPressed: null)` | Grey, as a Material control that is off |
| Move a row of a list | `OrderedList` | A long press on the row, the default gesture of `ReorderableListView`: no handle. The phone vibrates, and the row is a `LiftedRow`: another color, with a shadow. An action of the row, such as a new name, is a button at its end |
| Remove a row of a list | `SwipeToRemove` | Swipe to either side, or the action of a screen reader; a grey area with a red icon, and the row folds away |
| Question before an action | `confirm` (Podkast) | A dialog: "Cancel", then the action as a `FilledButton` |
| Subject of a page of the settings | `PageSection` in a `SectionPage` | A `SectionHeading`, a short grey text and buttons as wide as the text, on the background of the page, as in the other screens. A card is only for a setup step or a problem (`SetupCard`) |
| What an action or a key gives | `SectionPoint` | One line, after a check in the color of the app, or a grey cross for what it does not give |
| Key of a service | `KeyPage` | A `SectionPage` with one section for each service, and the state of the key at the right of the title. What the key gives always shows. With no key: how to get one, with the link to the website in the sentence, its fields, how the app keeps the key, and Save. With a key: only Remove. The page opened from the card of a refused key also tells how to get a new one |
| Group of settings | `SectionHeading` in a `SettingsPage` | As a section title |

## Colors

- The color of the app: `AppColors.brand`, from its seed: the section titles and
  their actions. The theme keeps it under the colors of a podcast.
- The colors of a podcast: `PodcastColors` (Podkast), from its cover. The
  rows, their icons and the player take them.
- Red (`error`): the icon of a swipe that removes, and a download that failed.
  Not a whole area, not a link: [decision 0008](decision/0008-softer-delete-colors.md).

## Components

### `packages/shared_ui`

| Component | File | What it is |
|---|---|---|
| `appTheme`, `AppColors` | `app_theme.dart` | The theme from a seed, and the color of the app |
| `SectionHeading` | `section_heading.dart` | A section title, with an action at its right |
| `TextLink` | `text_link.dart` | An underlined link, in the violet of the app with `brand` |
| `SettingsPage` | `settings.dart` | The settings, then the section "Other": the version and the sources |
| `HomeBar` | `home_bar.dart` | The top bar of the first screen: the logo, and the button of the settings at the right |
| `SpinningRefresh` | `spinning_refresh.dart` | Pull to refresh |
| `SpinningMark` | `spinning_refresh.dart` | The logo that turns in its disc |
| `cardRadius` | `layout.dart` | The corners of the cards, of the maps and of the inks: 12 px |
| `KeyPage` | `key_page.dart` | The page of the keys: for each service, what it gives, how to get a key, and the fields or Remove |
| `SectionPage`, `PageSection`, `SectionPoint`, `SectionButton` | `page_section.dart` | A page of the settings with a section for each subject |
| `ChoiceTile` | `choice_tile.dart` | A line of the settings with a few choices: a tap opens the list, with radio buttons |
| `TipsTile`, `TipsPage`, `TipFrame`, `TipFinger` | `tips_page.dart` | The line of the settings that opens the gestures of the app, their page, the small phone and the finger of the animations |
| `TipBar`, `TipRow`, `TipSwipedRow`, `TipRefresh`, `TipScenes` | `tip_parts.dart` | The parts of the animations of the tips |
| `LanguageTile` | `language_tile.dart` | The `ChoiceTile` that changes the language |
| `Explanation` | `explanation.dart` | A text that explains a page or a section |
| `BlinkingTarget` | `blinking_target.dart` | The part of a page that a card shows: the page scrolls to it, and it blinks |
| `SetupCard` | `setup_card.dart` | A card that asks for a setup step |
| `confirm` | `confirm.dart` | The question before an action |
| `Messages` | `messages.dart` | A short message at the bottom of the screen |
| `OrderedList` | `ordered_list.dart` | A list in the order of the user: a long press moves a row (`LiftedRow`), `SwipeToRemove` removes it |
| `SwipeToRemove` | `swipe_to_remove.dart` | A row that a swipe removes, and that unfolds when it comes |
| `ListDivider` | `list_divider.dart` | The line between the rows of a list |
| `ContentMessage` | `content_message.dart` | In place of the content: an icon, a text, and an action if one can help. `.failed` has "Try again" |
| `SliverContentMessage` | `content_message.dart` | A `ContentMessage` in the place that is left in a scroll view |

### Podkast (`apps/podkast/lib/src/ui`)

| Component | File | What it is |
|---|---|---|
| `EpisodeRow` | `episode_row.dart` | An episode in the colors of its podcast: strip, cover, titles |
| `EpisodeTile` | `podcast/episode_tile.dart` | An episode of a podcast page: badges, progress, play, menu |
| `DownloadBadge` | `podcast/episode_tile.dart` | The state of a download: ring, check, red icon |
| `PodcastRows` | `podcast_rows.dart` | The podcasts of the library, one row for each category, with drag and drop |
| `CategoryHeading` | `category_heading.dart` | The name of a category, in the style of a section title, with its counts |
| `EdgeFade` | `edge_fade.dart` | A row that scrolls to the side fades at the edge that hides a part of it |
| `PodcastChoicePage` | `podcast_choice_page.dart` | A list of podcasts with a check box, and one action for the chosen ones |
| `PodcastColors` | `podcast_colors.dart` | The colors of a podcast for a part of a page |

## Lists

| List | Row | Tap | Remove |
|---|---|---|---|
| Episodes of a podcast | `EpisodeTile` | Plays or pauses | Menu |
| Queue | `EpisodeRow` in an `OrderedList` | Plays it | `SwipeToRemove` |
| Downloads | `EpisodeRow` with a `DownloadBadge` | Nothing | `SwipeToRemove`: stops the download, deletes the file |
| Saved places of Meteok | `ListTile` in an `OrderedList` | Nothing: a button renames it | `SwipeToRemove` |
