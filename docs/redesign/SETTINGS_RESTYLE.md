# Settings restyle · implementation note

Owner request (Telegram 318943503 and the screenshots that follow): make
BeatBoss Settings look like the reference app's settings. The reference is a
layout and interaction pattern, not a feature list and not a source of assets.

## What the reference actually does

Hub (`Settings`):
- Uppercase, letter-spaced section labels: `LOOK`, `SCREENS`.
- One rounded card per section, rows separated by a hairline that starts and
  ends inside the card.
- Each row: coloured rounded-square icon tile, bold label, the current value in
  muted text, then a chevron.
- A rounded search field floating over the bottom of the list.

Page (Playlists, Albums, Artists, Appearance, Player, Tab bar, Themes):
- A live preview card pinned at the top: the real production surface rendered
  with the user's real content, not a mockup.
- Then a section label and a card whose first row holds visual option
  thumbnails: small renders of each choice, the selected one outlined with a
  label underneath.
- Then rows of switches, inline segmented controls for a three-way choice, and
  `value >` rows for anything with its own page.

## The kit that exists

`lib/features/settings/widgets/settings_kit.dart`, covered by
`test/features/settings_kit_test.dart`:

| Widget | Use |
| --- | --- |
| `SettingsSectionHeader(label)` | Uppercase label above a card |
| `SettingsGroupCard(children)` | Rounded card with hairline dividers |
| `SettingsIconTile(icon, color)` | Decorative coloured tile |
| `SettingsRow(label, value, icon, onTap, trailing, subtitle)` | One row; chevron only when it navigates; speaks `label, value` |
| `SettingsSwitchRow(label, value, onChanged)` | Row with a switch on the same baseline |

Still to add to the kit, each small and testable:
- `SettingsChoiceRow` for a three-way inline choice (the reference's
  `Movement speed  Slow | Normal | Fast`). BeatBoss has the same control on the
  motion page today.
- `SettingsThumbnailRow` for a visual option: a row of small production
  previews, one selected, label under each.
- `SettingsPreviewCard` for the pinned preview slot: a rounded card that hosts a
  real component and keeps its own height stable while the page scrolls.

## Where it goes

Hub: `lib/features/settings/settings_screen.dart`, the `entries` list around
line 545 and the `_SettingsPageScaffold`/group builders below it. Group the
existing entries under section labels that match what is already there
(Appearance, Playback, Library and downloads, Connections, About). Nothing is
reordered across groups beyond what the sections already imply, and every
existing entry keeps its destination.

Pages, in order of value:
1. `LyricsAppearancePage` and the motion page: they already preview live, so
   they convert to the kit with a pinned preview and thumbnail rows.
2. `HomeLayoutPicker`, `MiniPlayerPicker`, `NavigationPicker`,
   `PlayerDesignSettingsPage`, `SeekbarChoices`: each becomes thumbnails of the
   real layouts instead of text-only choices.
3. The appearance gallery keeps its own tile list; it is already a preview.

Previews must use production components: `QuickPickTile`, `TrackListTile`,
`PlayerSeekBar`, `CoverArt`, the real mini bars, with the user's current track or
a fixed fixture when nothing is playing. A preview never changes playback and
never saves a value until the page's own Apply.

## Rules

- No new setting, no new page, no new option that only exists in the reference
  app. Specifically not: Community Looks, Title as logo, Zoom into pages, Cover
  sources, CD variant, Podcasts, or any per-screen tab bar page BeatBoss does not
  have.
- No assets, icons, illustrations or names copied from the reference.
- Every existing option stays reachable. If a group is collapsed or moved, its
  destination still exists.
- Themes: colours come from `AppTheme` and the active `ColorScheme`, so all
  thirteen identities restyle at once. Radius from the identity's own tokens.
- RTL: use directional padding and `textAlign: TextAlign.end` for values; the
  chevron flips with the text direction.
- Screen readers: the icon tile is decorative; a row speaks its label and its
  current value; a switch row is one control, not two.

## Status

Converted so far (branch `redesign/ios-integration`):

- Hub: default branch, Mornye branch, Aurora branch, Liquid branch. All rows
  now show the icon tile, the label, the current value and a chevron that
  flips in RTL.
- Lyrics appearance page: the sample is pinned above the controls, the two
  sliders and two switches live in one card with their current reading.
- Motion page: grouped into Motion, Transparency and Haptics cards; speed and
  strength keep their chips, now with the selected value shown on the row.
- Mini player page: every design in one card with a check on the selected row
  and a rounded thumbnail of the design.
- Navigation page: style chips, the tab list, hidden pages and both size
  sliders in cards with section labels.
- Seekbar choices: style chips share one card.
- Home layout page: layout chips in a card, section labels for the preview and
  the sections list.
- Player controls page: section labels and card-wrapped chip groups; the
  favourite switch is a kit row.
- Start page page: the tab choices are kit rows in one card with a check on the
  selected one.

Deliberately left as they are, because the kit would make them worse:

- `player_design_settings.dart` is a swipeable carousel of full phone mockups
  with a page indicator and one apply button. It already is the reference
  app's thumbnail-choice pattern, at a larger scale.
- `app_icon_picker.dart` is a thumbnail grid with a check on the selected
  icon.
- `accent_theme_previews.dart` renders real theme previews; its list tiles are
  content inside those previews, not settings rows.
- `performance_page.dart` already uses cards with section labels.
- `cover_choices.dart` is a small radius dialog with live corner previews.

Still on the old row shapes:

- The cover radius dialog in `cover_choices.dart` (small, optional).

Done after the first status pass:

- Home layout page: the preview is now pinned above the scrolling sections
  list, and the reorder rows sit inside a card.
