# Workstream 3 - Retro Analog and Cyberpunk

Status: implementation delivered as a patch against `redesign/ios-integration`
at `13577113bac8b58609a3e4fac84a4fdb65f51f8f`. Code is **unverified**: no Flutter
SDK was available in this environment, so nothing here has been analysed,
formatted by `dart format`, built or rendered. Screenshots, tests, device checks
and Arabic font tuning stay in P19 as the owner asked.

Workstream 1 owns `AppUiStyle`, the shared switches, routes, Settings and
`docs/redesign/PROGRESS.md`. This patch touches none of them: every file is new,
and the two themes compile as library code until the enum cases exist.

## What is in the patch

| File | Purpose |
| --- | --- |
| `lib/core/theme/retro_analog_theme.dart` | Tokens and `buildTheme` for Retro Analog: paper labels, metal chassis, amber accent, `Fraunces` display / `SpaceMono` print, 6 px corners, 1.4 px rules |
| `lib/core/theme/cyberpunk_theme.dart` | Tokens and `buildTheme` for Cyberpunk: dark panel over a grid, notched-corner path and clipper, cyan cue with a reserved magenta `alert`, 2 px corners |
| `lib/features/player/widgets/playback_motion.dart` | `PlaybackSpin`, `PlaybackSweep`, `PlaybackPulse`, `themeTransition` - the single rule for playback-driven motion and its reduced-motion fallback |
| `lib/features/player/styles/retro_analog_players.dart` | `showRetroAnalogExpandedPlayer`, `RetroAnalogMobileMiniBar` - cassette deck, reels, tape window, physical dial, piano-key transport |
| `lib/features/player/styles/cyberpunk_players.dart` | `showCyberpunkExpandedPlayer`, `CyberpunkMobileMiniBar` - instrument panel, notched artwork frame, segmented seek, angular transport |
| `lib/features/home/styles/retro_analog_home.dart` | `RetroAnalogHomeView` - Dashboard composition: printed title plate, console knobs, now-spinning readout, shared shelves |
| `lib/features/home/styles/cyberpunk_home.dart` | `CyberpunkHomeView` - Dashboard composition: panel header, real counts, transport readout, shared shelves |

Both Home views take the same constructor as `MonolithHomeView`
(`controller`, `recent`, `onNavigate`) and reuse the shared sections
(`QuickPicksSection`, `HomePlaylistsSection`, `MadeForYouSection`,
`TrackShelfSection`, `FansSection`, `ChartsSection`, `RecentlyPlayedSection`,
`AddonCatalogSection`, `TagSections`, `HomeOfflineSection`). There is no copied
page tree and no palette-only variant: the composition, header and readouts are
the identity.

## Roles each theme owns

Both token files expose the full role set the design system asks for, so no
screen has to borrow a colour from another meaning: `defaultAccent` (primary),
`onAccent` / `paperInk` (on-primary), `cardBackground` (surface),
`bodyText` (on-surface), `mutedText` (secondary text), `rule` / `grid`
(separators), `focus`, `disabled`, `destructive`, `warning`, `success`, and
`alert` for Cyberpunk. `buildTheme` maps them onto `ColorScheme.error` /
`.tertiary`, `focusColor`, `disabledColor`, `hoverColor` and `splashColor`.
Every call site still pairs a status colour with an icon or a word, so colour
is never the only signal.

## Playback states and reduced motion

One contract, enforced in `playback_motion.dart` rather than at each call site.

| State | Retro Analog | Cyberpunk |
| --- | --- | --- |
| Playing | Both reels turn (2.6 s per revolution), tape pack shifts with position, counter runs, top strip prints `RUN` | One 3.4 s scan pass across the artwork, `PLAYING` with a filled square, active frame edge in accent |
| Paused | Reels hold the angle they stopped at, `STOP` printed | Scan parks at centre, `PAUSED` with a hollow square |
| Buffering | Reels still, top strip prints `CUE`, mini bar prints `CUEING`, dial disabled | Scan parked, `CUEING`, transport dimmed but usable |
| Reduced motion (`MediaQuery.disableAnimations` / accessible navigation / `MotionScope.reduced`) | No rotation at all; counter, tape window and dial still show true position | No scan; state word, segmented seek and active frame carry the same information |
| `TickerMode` off (tab offstage) | Controller stops with the ticker | Same |

`PlaybackPulse` asserts a period of at least 1.2 s so no call site can introduce
flashing. Both themes report state with a word and a shape, never colour alone.
Neither player issues transport commands it was not asked for: previews and
readouts call `togglePlayPause`, `nextTrack`, `previousTrack`, `seekTo`,
`toggleShuffle` and `toggleLoop` only from a user gesture.

Seek gestures commit on release (`onHorizontalDragEnd`), not on every drag
frame, so a scrub is one seek instead of a seek storm.

## Registration steps for the integrator

Apply in this order; each step is independent of the others until the enum case
exists, and the app stops compiling at step 1 until the switch arms in step 2-4
are in place.

1. `lib/core/theme/app_theme.dart` - imports and enum:

```dart
import 'cyberpunk_theme.dart';
import 'retro_analog_theme.dart';

enum AppUiStyle {
  beatboss('beatboss', 12),
  aurora('aurora', 16),
  mornye('mornye', MornyeTheme.radiusCover),
  monolith('monolith', 0),
  liquid('liquid', 16),
  nightGlow('nightGlow', 22),
  outlinePop('outlinePop', 14),
  retroAnalog('retroAnalog', RetroAnalogTheme.defaultCoverRadius),
  cyberpunk('cyberpunk', CyberpunkTheme.defaultCoverRadius);
```

Storage ids are `retroAnalog` and `cyberpunk`, matching the existing camel-case
convention, and are new values appended after `outlinePop`: nothing is
renumbered and `uiStyleFromString` keeps falling back to `beatboss`.

2. `AppUiStyle.defaultAccent` (line 27) - replace the ternary with a switch:

```dart
  Color get defaultAccent => switch (this) {
        AppUiStyle.monolith => MonolithTheme.defaultAccent,
        AppUiStyle.retroAnalog => RetroAnalogTheme.defaultAccent,
        AppUiStyle.cyberpunk => CyberpunkTheme.defaultAccent,
        _ => const Color(0xFF1DB954),
      };
```

3. `AppTheme.previewPalette` (lines 105 and 110) - tint and strength:

```dart
      AppUiStyle.retroAnalog => RetroAnalogTheme.panelTint(dark),
      AppUiStyle.cyberpunk => CyberpunkTheme.panelTint(dark),
...
      AppUiStyle.retroAnalog => RetroAnalogTheme.panelTintStrength,
      AppUiStyle.cyberpunk => CyberpunkTheme.panelTintStrength,
```

4. `shellBackground` (128), `sidebarBackground` (148), `cardBackground` (167):

```dart
      case AppUiStyle.retroAnalog:
        return RetroAnalogTheme.scaffoldBackground(isDark);
      case AppUiStyle.cyberpunk:
        return CyberpunkTheme.scaffoldBackground(isDark);
```

5. `_surfaceTheme` radius (219): `AppUiStyle.retroAnalog => 6.0,`
   `AppUiStyle.cyberpunk => 2.0,`. The edge border can stay `BorderSide.none`
   for both; each theme sets its own hairline in `buildTheme`.

6. `_buildDarkTheme` (342) and `_buildLightTheme` (506) - add before the shared
   fallback, next to the Liquid return:

```dart
    if (uiStyle == AppUiStyle.retroAnalog) {
      return _withFluidTransitions(RetroAnalogTheme.buildTheme(
        isDark: true, accent: resolvedAccent, fontFamily: fontFamily));
    }
    if (uiStyle == AppUiStyle.cyberpunk) {
      return _withFluidTransitions(CyberpunkTheme.buildTheme(
        isDark: true, accent: resolvedAccent, fontFamily: fontFamily));
    }
```

7. `lib/features/shared/beatboss_motion.dart` `MotionScope.tempo` (18):
   `AppUiStyle.retroAnalog => .86,` (mechanical, slightly slow) and
   `AppUiStyle.cyberpunk => 1.0,` (controlled, never accelerated).

8. `lib/features/settings/appearance_gallery.dart` `styleName` (9):
   `AppUiStyle.retroAnalog => s.uiThemeRetroAnalog,` and
   `AppUiStyle.cyberpunk => s.uiThemeCyberpunk,`. Add four keys to
   `lib/core/l10n/app_strings.dart` (getter plus every locale map, English and
   Arabic at minimum, matching how the other `uiTheme*` keys are written):

```
'uiThemeRetroAnalog': 'Retro Analog'
'uiThemeRetroAnalogSub': 'Paper labels, metal deck and turning reels'
'uiThemeCyberpunk': 'Cyberpunk'
'uiThemeCyberpunkSub': 'Grid panel, notched frames and bright status cues'
```

9. `lib/features/home/home_screen.dart` - add imports and dispatch next to the
   Monolith branch (~158):

```dart
    if (uiStyle == AppUiStyle.retroAnalog) {
      return RetroAnalogHomeView(
        controller: _controller, recent: recent, onNavigate: _goTo);
    }
    if (uiStyle == AppUiStyle.cyberpunk) {
      return CyberpunkHomeView(
        controller: _controller, recent: recent, onNavigate: _goTo);
    }
```

10. `lib/features/player/player_bar.dart` (189 and the mini-design branch) and
    `lib/features/player/desktop_fullscreen_player.dart` (33) - dispatch the
    docked strip and the expanded player:

```dart
    if (uiStyle == AppUiStyle.retroAnalog) {
      return SafeArea(
        top: false, bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(0, 0, 0, bottomInset),
          child: RetroAnalogMobileMiniBar(
              track: track, player: player, isDark: isDark),
        ),
      );
    }
    if (uiStyle == AppUiStyle.cyberpunk) {
      // same shape with CyberpunkMobileMiniBar
    }
```

and in every place that opens an expanded player for a style
(`switch (uiStyle)` in `player_bar.dart`, the player route in
`desktop_fullscreen_player.dart`), `showRetroAnalogExpandedPlayer(context)` /
`showCyberpunkExpandedPlayer(context)`.

## Compile-blocking switch sites

Adding the two enum cases makes every exhaustive switch without a `_` default
fail to compile. This is the full list at the snapshot, with the value that fits
each identity. Sites marked "default" already have a `_` arm and need nothing.

| File | Line | Decides | Retro Analog | Cyberpunk |
| --- | --- | --- | --- | --- |
| `core/theme/app_theme.dart` | 105, 110, 219 | preview tint, radius | step 3, 5 above | step 3, 5 above |
| `features/app_shell.dart` | 599-664 | tab icons | `Icons.home_outlined` family (default arm) | same |
| `features/app_shell.dart` | 693 | nav radius | 6 | 2 |
| `features/app_shell.dart` | 702 | selected tab fill | `AppTheme.primaryGreen` at .14/.10 | accent at .16/.12 |
| `features/library/library_screen.dart` | 840, 851, 862 | hub radius, fill, border | 6 / paper / rule | 2 / panel / grid |
| `features/lyrics/lyrics_screen.dart` | 64, 113, 138 | sheet radius and actions | 6 | 2 |
| `features/player/player_bar.dart` | 189 | mini bar dispatch | step 10 | step 10 |
| `features/search/search_screen.dart` | 307, 477, 492, 1409 | icons, field fill, cover radius | 6 | 2 |
| `features/settings/settings_screen.dart` | 3581 | group radius | 6 | 2 |
| `features/shared/addon_detail_screen.dart` | 365, 417, 488, 511, 658, 673 | panel shape, icon | 6 / `Icons.album_rounded` | 2 / `Icons.graphic_eq_rounded` |
| `features/shared/beatboss_motion.dart` | 18 | tempo | .86 | 1.0 |
| `features/shared/cover_frame.dart` | 41, 51 | cover border, shadow | `Border.all(rule, 1)` / soft shadow | `Border.all(grid, 1)` / no shadow |
| `features/shared/quick_pick_tile.dart` | 119, 180 | tile radius, side | 6, rule 1 px | 2, grid 1 px |
| `features/shared/track_list_tile.dart` | 102 | row radius | 6 | 2 |
| `features/home/home_screen.dart` | 143+ | Home view | step 9 | step 9 |
| `features/settings/appearance_gallery.dart` | 9 | gallery label | step 8 | step 8 |

`player_seekbar.dart:56`, `particle_orb_visualizer.dart:531` and
`reactive_scene.dart:137` also switch, but on seekbar style and visualizer
style rather than on `AppUiStyle`, so the two new enum cases do not touch them.

Optional identity touch for the integrator (per-style visualizer defaults are
P11 and integrator-owned): the existing `analogVu` renderer ("Analog VU Meter")
is the natural default for Retro Analog, and `infinityTunnel` for Cyberpunk.
Both players open the real visualizer route, so no new renderer is needed.

## Not done here

- No build, analysis, format, test, screenshot or device check. The only checks
  run were structural: balanced delimiters, every private symbol declared in its
  own file, and every cross-file member used verified to exist at the snapshot.
- No Settings sub-pages of its own. Both themes read the existing global
  appearance, motion and player settings; there is no new stored key, so there is
  nothing to migrate and nothing to add to the backup scope.
- Light appearance is implemented from the same tokens but has not been
  rendered; Retro Analog light is paper-on-paper by design and needs the
  contrast pass that P19 owns.
- Arabic: `RetroAnalogTheme.displayFamily` is `Fraunces`, which has no Arabic
  coverage, so the existing `PlexArabic` fallback still decides Arabic text.
  Font tuning stays deferred to P19.
