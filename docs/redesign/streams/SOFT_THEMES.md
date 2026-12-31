# Workstream 4 — Soft Touch and Soft 3D

Implementation note for the integrator. Base commit `13577113bac8b58609a3e4fac84a4fdb65f51f8f`
(`redesign/ios-integration`). This stream adds two visual identities and the shared
pressed-state model they use. It does not touch common enums, routes, settings, the
gallery, `PROGRESS.md` or any existing theme file.

Status: **code complete, unverified on device.** Screenshots, tests, device checks and
Arabic font tuning are deferred to P19 by the owner. Analyzer and headless render
results are recorded below.

## Files

| File | Purpose |
| --- | --- |
| `lib/core/theme/soft_controls.dart` | Contrast math, one motion policy, `SoftPressStyle`, `SoftPressable`, `SoftThumbShape`, `SoftDivider`. Theme-neutral; both identities share it. |
| `lib/core/theme/soft_touch_theme.dart` | `SoftTouchTheme`: palette, type scale, geometry, press styles, full `ThemeData`. |
| `lib/core/theme/soft_3d_theme.dart` | `Soft3DTheme`: palette, bevel depth tokens, inset gradient, type scale, full `ThemeData`. |
| `lib/features/home/styles/soft_touch_home.dart` | `SoftTouchHomeView` — editorial Home. |
| `lib/features/home/styles/soft_3d_home.dart` | `Soft3DHomeView` — bento Home with pressed-in tiles. |
| `lib/features/player/styles/soft_touch_players.dart` | `SoftTouchMobileMiniBar`, `SoftTouchDesktopBar`, `showSoftTouchExpandedPlayer` (Classic Square portrait player). |
| `lib/features/player/styles/soft_3d_players.dart` | `Soft3DMobileMiniBar`, `Soft3DDesktopBar`, `showSoft3DExpandedPlayer` (Vinyl portrait player with a deck and a spinning disc). |

Stable ids: `softTouch` and `soft3d` (`AppUiStyle.storageId` convention: camelCase, like
`nightGlow` and `outlinePop`). Do not renumber or reorder existing values.

Note the separate, older id space: `CollectionTreatment` already uses `soft_touch` and
`soft_3d` (snake_case) for the P06-02 header candidates. They are different enums; keep
both spellings.

## Design

### Soft Touch — warm neutral, editorial

- Canvas `#FAF6F1` light / `#1B1815` dark. Panels `#FFFFFF` / `#262220`. Inset wells
  `#F2ECE4` / `#15120F`. Ink `#2B2622` / `#F5EFE8`. Secondary `#6E6459` / `#BEB2A5`.
  Separator `#E7DDD2` / `#3B3531`. Control outline `#8C8073` / `#8A8076`.
- Geometry: panel radius 26, control radius 22, sheet 30, pills fully round.
  One wide low-opacity shadow (`blur 22`, `spread -4`, `y 10`) and a 1px warm border
  instead of material elevation.
- Type: rounded family fallbacks (`SF Pro Rounded`, `Avenir Next`, `Nunito`), generous
  line height (body 1.5, display 1.18), weight 600 rather than 700+.
- Motion: gentle. Press = 1px travel, 0.986 scale, tonal settle in 110 ms, release
  190 ms. No bounce, no overshoot.
- Composition: single-column editorial Home with a full-width cover story and one
  primary play action; whitespace (30–34 logical pixels) separates sections instead of
  dividers. Now Playing is the Classic Square design.

### Soft 3D — raised controls, bento

- Canvas `#EEF1F6` / `#171A20`. Panels and raised surfaces `#FFFFFF` / `#262B34`.
  Inset `#E3E7EF` / `#14171C`. Ink `#1A1E26` / `#F2F5FA`. Secondary `#59616F` /
  `#AAB3C2`. Separator `#D8DDE7` / `#313743`. Control outline `#767F90` / `#6E7889`.
- Depth tokens: `depthRest = 5`, `depthPressed = 1`. A raised surface carries a light
  top-left rim (`-2,-2`) plus a soft bottom-right shade (`+2,+5`). A pressed surface
  drops the shadow, draws a top-dark/bottom-light inset gradient and travels the full
  4 logical pixels, so press and release read as physical states.
- Geometry: radius 18, card 20, sheet 26, chips 14. Type is tighter than Soft Touch
  (display weight 700, letter spacing −0.6, body height 1.38).
- Motion: short spring-free settle. Press 110 ms, release 190 ms. The vinyl disc turns
  only while playing and only when motion is allowed.
- Composition: two-column bento Home of raised tiles, one continue tile with the single
  pressed-in play disc, count tiles for library and downloads. Now Playing is the Vinyl
  design: grooved disc, tonearm, transport inside a sunken deck.

### Pressed, selected, focus and disabled states

`SoftPressable` is the one press model for both identities. It owns rest, hover,
keyboard focus, pressed, selected and disabled, and it animates only between the
`SoftPressStyle` states the theme supplies.

- Pressed: tonal fill change, border change, depth collapse (Soft 3D only) and travel.
- Selected: accent-tinted fill plus a 1.5–2px accent outline, so selection never depends
  on colour alone; the widget also reports `Semantics.selected`.
- Focus: outline brightens to 1.5px and Enter/Space/Select activate the control, so
  keyboard users are not limited to touch.
- Disabled: 55% opacity, border softened, no press response, `Semantics.enabled = false`.
- Reduce Motion (`MediaQuery.disableAnimationsOf` / `accessibleNavigation`): every state
  change still happens, with zero duration and no travel or scale.
- High Contrast (`pressStyle(highContrast: true)`): shadows, bevels and inset gradients
  are dropped for a 1.5px outline and a tonal fill. Callers pass
  `MediaQuery.highContrastOf(context)`.

### Theme-wide pressed states

`ThemeData` carries the same model beyond `SoftPressable`: button overlays resolve on
`WidgetState.pressed`, `iconButtonTheme` press fills, `splashFactory: NoSplash` for
Soft 3D (a ripple would fight the bevel), slider thumbs use `SoftThumbShape` with a
drawn ring so the knob keeps a 3:1 edge over the active track, the inactive track and
the canvas, and `highlightColor` covers shared `InkWell` rows on playlist and library
screens that this stream does not edit.

## Measured contrast (WCAG 2.1)

Ratios computed from the shipped tokens. AA needs 4.5:1 for body text and 3:1 for large
text and meaningful non-text UI (outlines, focus rings, selected markers).

| Pair | Soft Touch light | Soft Touch dark | Soft 3D light | Soft 3D dark |
| --- | --- | --- | --- | --- |
| ink / canvas | 13.91 | 15.48 | 14.75 | 15.95 |
| ink / panel | 14.97 | 13.81 | 16.70 | 14.06 |
| ink / raised | 14.74 | 12.26 | 16.70 | 13.01 |
| ink / inset well | 12.75 | 16.35 | 13.47 | 16.44 |
| secondary / canvas | 5.38 | 8.50 | 5.51 | 8.25 |
| secondary / panel | 5.78 | 7.58 | 6.24 | 7.27 |
| secondary / raised | 5.70 | 6.73 | 6.24 | 6.72 |
| control outline / canvas | 3.58 | 4.57 | 3.56 | 3.91 |
| danger / panel | 5.69 | 7.69 | 5.69 | 7.49 |
| success / panel | 6.32 | 9.36 | 6.47 | 9.12 |
| warning / panel | 6.61 | 9.28 | 6.61 | 9.04 |

Accent handling, because a user accent can be pale:

- `accentText()` darkens or lightens the accent until it clears 4.5:1 on the canvas.
  Measured after adjustment, light appearance: green `#14823B` 4.55, blue `#326ED1`
  4.55, amber `#935F07` 5.03, lime `#4F7A0D` 4.73, silver `#67686A` 5.18, crimson
  `#CF3650` 4.54. Dark appearance keeps every tested accent unchanged at 4.74 or better.
- `accentOutline()` does the same at the 3:1 non-text threshold for selected outlines
  and focus rings (light: 3.02–3.42 for the six tested accents).
- `SoftContrast.on()` picks black or white for text and icons on an accent fill by
  measured ratio, not by taste. For every preset accent except dark-only ones this
  yields black (for example 8.12:1 on `#1DB954` where white would be 2.59:1). That is
  deliberate: a white label on the Spotify green preset fails AA.

## Integration for the integrator

Two enum values, then the compile errors that follow. Everything below is in files this
stream does not own.

### 1. `lib/core/theme/app_theme.dart`

```dart
import 'soft_3d_theme.dart';
import 'soft_touch_theme.dart';

enum AppUiStyle {
  beatboss('beatboss', 12),
  // ... existing values unchanged ...
  outlinePop('outlinePop', 14),
  softTouch('softTouch', SoftTouchTheme.radius),
  soft3d('soft3d', Soft3DTheme.radius);
```

`shellBackground`, `sidebarBackground` and `cardBackground` take:

```dart
case AppUiStyle.softTouch:
  return SoftTouchTheme.scaffoldBackground(isDark); // sidebar / card equivalents exist
case AppUiStyle.soft3d:
  return Soft3DTheme.scaffoldBackground(isDark);
```

`_surfaceTheme` radius switch: `AppUiStyle.softTouch => SoftTouchTheme.radius`,
`AppUiStyle.soft3d => Soft3DTheme.radius`.

`_buildDarkTheme` and `_buildLightTheme`, before the shared fallback:

```dart
if (uiStyle == AppUiStyle.softTouch) {
  return _withFluidTransitions(SoftTouchTheme.buildTheme(
    isDark: true, accent: resolvedAccent, fontFamily: fontFamily));
}
if (uiStyle == AppUiStyle.soft3d) {
  return _withFluidTransitions(Soft3DTheme.buildTheme(
    isDark: true, accent: resolvedAccent, fontFamily: fontFamily));
}
```

### 2. `lib/features/shared/beatboss_motion.dart`

`MotionScope.tempo`: `AppUiStyle.softTouch => 1.0`, `AppUiStyle.soft3d => .94`.

### 3. `lib/features/home/home_screen.dart`

```dart
import 'styles/soft_3d_home.dart';
import 'styles/soft_touch_home.dart';

if (uiStyle == AppUiStyle.softTouch) {
  return SoftTouchHomeView(
      controller: _controller, recent: recent, onNavigate: _goTo);
}
if (uiStyle == AppUiStyle.soft3d) {
  return Soft3DHomeView(
      controller: _controller, recent: recent, onNavigate: _goTo);
}
```

The existing `HomeLayout` check runs first, so a user-chosen Editorial or Bento layout
still wins over the theme's own Home. That is the intended order.

### 4. `lib/features/player/player_bar.dart`

```dart
import 'styles/soft_3d_players.dart';
import 'styles/soft_touch_players.dart';
```

Mini bar, before the shared fallback container:

```dart
if (uiStyle == AppUiStyle.softTouch || uiStyle == AppUiStyle.soft3d) {
  final soft3d = uiStyle == AppUiStyle.soft3d;
  return Padding(
    padding: EdgeInsets.fromLTRB(isMobile ? 10 : 14, 0, isMobile ? 10 : 14,
        (widget.avoidBottomInset ? 6 : 4) + bottomInset),
    child: SizedBox(
      height: isMobile ? 62 : 76,
      child: isMobile
          ? (soft3d
              ? Soft3DMobileMiniBar(track: track, player: player, isDark: isDark)
              : SoftTouchMobileMiniBar(track: track, player: player, isDark: isDark))
          : (soft3d
              ? Soft3DDesktopBar(
                  track: track, player: player, isDark: isDark,
                  isLyricsOpen: _lyricsOverlay != null,
                  onLyricsTap: () => _toggleLyrics(context, isDark),
                  onCloseLyrics: _removeLyricsOverlay)
              : SoftTouchDesktopBar(
                  track: track, player: player, isDark: isDark,
                  isLyricsOpen: _lyricsOverlay != null,
                  onLyricsTap: () => _toggleLyrics(context, isDark),
                  onCloseLyrics: _removeLyricsOverlay)),
    ),
  );
}
```

In the `design != null` mini-strip switch, before `default`:

```dart
case AppUiStyle.softTouch:
  showSoftTouchExpandedPlayer(context);
  break;
case AppUiStyle.soft3d:
  showSoft3DExpandedPlayer(context);
  break;
```

### 5. `lib/features/settings/appearance_gallery.dart`

`styleName`: `AppUiStyle.softTouch => SoftTouchTheme.label`,
`AppUiStyle.soft3d => Soft3DTheme.label`. If gallery names should be localized, add
`uiThemeSoftTouch` / `uiThemeSoft3D` to `AppStrings` and use those instead; the theme
constants are English fallbacks.

### 6. Everything else that breaks

Adding the two enum values makes every exhaustive `AppUiStyle` switch a compile error.
At base `13577113` that is 36 sites in 11 files, measured with `flutter analyze`:

| File | Sites |
| --- | --- |
| `lib/features/app_shell.dart` | 10 (dock icons, 599–702) |
| `lib/features/shared/addon_detail_screen.dart` | 6 (365–673) |
| `lib/features/search/search_screen.dart` | 4 (307–1409) |
| `lib/core/theme/app_theme.dart` | 4 (132–221) |
| `lib/features/lyrics/lyrics_screen.dart` | 3 (64–138) |
| `lib/features/library/library_screen.dart` | 3 (840–862) |
| `lib/features/shared/quick_pick_tile.dart` | 2 (119, 180) |
| `lib/features/shared/track_list_tile.dart` | 1 (102) |
| `lib/features/shared/beatboss_motion.dart` | 1 (18) |
| `lib/features/settings/settings_screen.dart` | 1 (3581) |
| `lib/features/settings/appearance_gallery.dart` | 1 (9) |

Line numbers shift once other streams land. For the secondary surfaces the theme's
`ThemeData` already supplies panels, borders, type and pressed overlays, so the safe
minimal arm is to mirror the `beatboss` arm of each switch; the icon switches in
`app_shell.dart` need a deliberate choice. Suggested: Soft Touch
`CupertinoIcons.house` / `house_fill`, Soft 3D `Icons.dashboard_outlined` /
`Icons.dashboard`.

### 7. Existing Soft Touch / Soft 3D colours in `CollectionHero`

`lib/features/shared/collection_hero.dart` already carries P06-02 header-candidate
palettes for these two identities, chosen before the themes existed:
`softTouch = (0xff312528, 0xfffff3ec, 0xffffbbba, 0xff89364e)` (warm plum / peach) and
`soft3d = (0xff22263b, 0xffe9eefa, 0xffbcbaff, 0xff493a9c)` (blue-violet / lavender).
The theme palettes in this stream are the neutral ones DESIGN_SYSTEM.md describes, so
a playlist header would currently look tinted while the surrounding app does not.

Pick one: retint those two treatment tuples to the theme palettes (preferred for
coherence), or keep the tinted header as a deliberate accent and say so in the progress
log. Either way it is a two-line change in `collection_hero.dart`, owned by the
integrator.

## Verification

- `flutter analyze` on the seven files: **0 errors, 0 warnings.** The only notices are
  the repo-wide `deprecated_member_use` infos for `package:flutter/material.dart`, which
  every existing theme file also reports on this Flutter version. The vendored
  `packages/audio_service_win` errors are pre-existing and unrelated.
- Headless renders (Flutter 3.50.4, `flutter test --update-goldens`, widget fixtures at
  390 × 844 and 320 × 640 logical pixels, 3× DPR, light and dark): palette, panels, type
  scale, `SoftPressable` rest/selected/pressed, switch, slider, filled and outlined
  buttons, and the accent-label panel all render without overflow. The pressed capture
  differs from the rest capture by 280,289 bytes of the 390 × 844 frame, confirming the
  pressed state actually renders rather than matching rest. The one overflow the narrow
  fixture reported was in the probe's own two-button row, not in a theme component;
  the probe now wraps that row and the 320 × 640 run is clean for both identities.
- Pressed-state defect found and fixed during that check: the first capture was
  byte-identical to rest because a single `pump` after `startGesture` advanced the clock
  but never drew the settled frame. Re-pumping showed the intended inset.
- Slider thumb defect found and fixed: the Material thumb was a white circle with no
  defined edge, under 3:1 over the inactive track. Replaced with `SoftThumbShape`, which
  draws a ringed knob.
- Not verified, deliberately deferred to P19: the two Home views and both Now Playing
  screens inside the running app, real device rendering, RTL and Arabic typography,
  text scaling, VoiceOver order, playback, and performance. These screens need live
  services (`AudioPlayerService`, `HomeController`, Hive-backed settings) that a widget
  fixture cannot stand up, so their layouts are analyzer-checked only. **Do not record
  them as visually approved.**
- No build, simulator, device, signing or network action was taken. No credential was
  created or used.

## Limits

- Desktop fullscreen player (`desktop_fullscreen_player.dart`) is not themed by this
  stream; it keeps the existing generic layout. Mobile is the primary target.
- Dynamic artwork colours (`useDynamicPlayerColors`) are intentionally ignored by both
  identities: the warm-neutral and cool-neutral canvases are the identity, and tinting
  them from cover art would collapse the two themes into each other. The preference
  still applies to every other style.
- Lyric, queue, search, library and download screens are styled through `ThemeData` and
  the shared components only. No page tree was copied for them; cross-route polish for
  these two identities belongs to the workstream 5 continuity pass.
- Per-style persistence needs no new code: `SettingsService` already keys profiles by
  `appearance_v1_<storageId>`, so both identities get independent accent, layout,
  start page, navigation and reset behaviour from the moment the enum values exist.
- The vinyl disc rotation is a plain `AnimationController` loop and stops when playback
  stops or motion is reduced. It was not measured on hardware.
