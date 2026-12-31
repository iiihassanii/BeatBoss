# Stream 2 — AMOLED Black and Monochrome

Status: implementation ready for integration. Not merged, not published, no
screenshots or tests yet (owner deferred them to P19). Base SHA
`13577113bac8b58609a3e4fac84a4fdb65f51f8f` on `redesign/ios-integration`.

This stream owns only the files below. Everything in section 3 belongs to the
integrator: common enums, routes, settings, strings and the progress log.

## 1. What is implemented

| File | Contents |
| --- | --- |
| `lib/core/theme/amoled_theme.dart` | Tokens + `ThemeData` for AMOLED Black: `#000000` canvas, `#050505` cards, 1px hairlines instead of borders, 12px radius, readable secondary type, `defaultAccent` `#64D2FF` resolved for contrast. |
| `lib/core/theme/monochrome_theme.dart` | Tokens + `ThemeData` for Monochrome: grayscale only (`tone()` converts any stored accent to a grey of the same perceived lightness), 6px radius, 1px rules, weight- and tracking-led type scale, `MonochromeTag` state label. |
| `lib/features/home/styles/amoled_home.dart` | `AmoledHomeView` — Minimal composition: eyebrow + sentence-case title, one hero (last played track, large cover, Play), then plain pick rows separated by hairlines, then the shared production shelves. |
| `lib/features/home/styles/monochrome_home.dart` | `MonochromeHomeView` — Compact composition: index header with counts, "now" strip with `▸` marker and `PLAYING/PAUSED` tag, numbered dense rows (`01…10`) with a spelled-out `ON` state, then the shared production shelves. |
| `lib/features/player/styles/amoled_players.dart` | `AmoledMobileMiniBar`, `AmoledDesktopBar`, `showAmoledExpandedPlayer` (Minimal player: centred art, hairline timeline, quiet transport). |
| `lib/features/player/styles/monochrome_players.dart` | `MonochromeMobileMiniBar`, `MonochromeDesktopBar`, `showMonochromeExpandedPlayer` (Lyrics Focus player: three-line lyric block with the active line in the heaviest weight, spelled-out `SHUF ON` / `REP ONE` / `SAVED` states, no lyrics fallback as typography). |

Both Home views read real `HomeController` data and reuse the production
sections (`QuickPicks`-equivalent rows, `MadeForYouSection`,
`TrackShelfSection`, `FansSection`, `ChartsSection`, `RecentlyPlayedSection`,
`HomePlaylistsSection`, `AddonCatalogSection`, `TagSections`,
`HomeOfflineSection`) so playback, resolution and offline behaviour are the
existing code paths, not copies.

Both players use the shared `PlayerSeekBar`, `PlayerSwipeDismissWrapper`,
`LivePlayerShortcuts`, `MarqueeText`, `CoverArt` and the user's seekbar style,
height and amplitude settings. No new page trees, no palette-only variants.

Out of scope by design:

- The playlist, library, search, queue, lyrics, downloads and settings surfaces
  follow `ThemeData` + `AppTheme.shellBackground/cardBackground` + the radius
  switches listed in section 4, so they inherit the identity without a new
  page tree.
- Desktop fullscreen keeps the shared `DesktopFullscreenPlayer`. No
  `AmoledDesktopFullscreenPlayer` is needed; the shared player reads the same
  theme. Add one later only if the owner asks for a distinct fullscreen
  composition.
- Screenshots, widget tests, device checks and Arabic font tuning stay in P19.

## 2. Persistence and previews

Nothing new is stored. Per-theme independence already exists:
`SettingsService._profileKey(style)` (`appearance_v1_<storageId>`) plus
`_appearanceDefaults(style)`. Adding the two enum values with stable
`storageId`s (`amoledBlack`, `monochrome`) gives each identity its own accent,
player design, seekbar style and radius, and keeps every existing value
unchanged. `uiStyleFromString` already falls back to `beatboss` for unknown
strings, so a downgrade cannot crash on a stored `monochrome`.

The gallery card is the live preview: `AppearanceGallery` builds
`AppTheme.buildDarkTheme/buildLightTheme(uiStyle: style)` per entry, so once the
builders route to `AmoledTheme`/`MonochromeTheme` the card shows the real
resolved theme. Selection still requires the explicit Apply action that already
exists.

## 3. Registration lines (integrator)

Verified: with these edits applied in a scratch checkout, `flutter analyze lib`
reports **0 errors** (Flutter 3.50.4 / Dart 3.14.4). The wildcard fallbacks in
section 4 are the only stand-in; use real values there.

### 3.1 `lib/core/theme/app_theme.dart`

```dart
import 'amoled_theme.dart';
import 'monochrome_theme.dart';
```

```dart
enum AppUiStyle {
  // ... existing values unchanged ...
  outlinePop('outlinePop', 14),

  // Stream 2. New values only; no existing storageId is renumbered.
  amoledBlack('amoledBlack', AmoledTheme.radius),
  monochrome('monochrome', MonochromeTheme.radius);
```

```dart
  Color get defaultAccent => switch (this) {
        AppUiStyle.monolith => MonolithTheme.defaultAccent,
        AppUiStyle.amoledBlack => AmoledTheme.defaultAccent,
        AppUiStyle.monochrome => MonochromeTheme.defaultAccent,
        _ => const Color(0xFF1DB954),
      };
```

Add to `shellBackground`, `sidebarBackground` and `cardBackground`:

```dart
      case AppUiStyle.amoledBlack:
        return AmoledTheme.scaffoldBackground(isDark); // sidebar/card variants
      case AppUiStyle.monochrome:
        return MonochromeTheme.scaffoldBackground(isDark); // ditto
```

Add to the `radius` switch in `_surfaceTheme`:

```dart
      AppUiStyle.amoledBlack => AmoledTheme.radius,
      AppUiStyle.monochrome => MonochromeTheme.radius,
```

Add to `_buildDarkTheme` and `_buildLightTheme` (before the generic fallback):

```dart
    if (uiStyle == AppUiStyle.amoledBlack) {
      return _withFluidTransitions(AmoledTheme.buildTheme(
        isDark: true, // false in the light builder
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
    if (uiStyle == AppUiStyle.monochrome) {
      return _withFluidTransitions(MonochromeTheme.buildTheme(
        isDark: true, // false in the light builder
        accent: resolvedAccent,
        fontFamily: fontFamily,
      ));
    }
```

### 3.2 `lib/features/home/home_screen.dart`

```dart
import 'styles/amoled_home.dart';
import 'styles/monochrome_home.dart';
```

```dart
    if (uiStyle == AppUiStyle.amoledBlack) {
      return AmoledHomeView(
        controller: _controller,
        recent: recent,
        onNavigate: _goTo,
      );
    }
    if (uiStyle == AppUiStyle.monochrome) {
      return MonochromeHomeView(
        controller: _controller,
        recent: recent,
        onNavigate: _goTo,
      );
    }
```

Place both after the Liquid branch and before the shared fallback, so the
`homeLayout` override at the top of `build` still wins.

### 3.3 `lib/features/player/player_bar.dart`

```dart
import 'styles/amoled_players.dart';
import 'styles/monochrome_players.dart';
```

In the expanded-player `switch (uiStyle)` (inside the mini strip `open`
callback):

```dart
              case AppUiStyle.amoledBlack:
                showAmoledExpandedPlayer(context);
                break;
              case AppUiStyle.monochrome:
                showMonochromeExpandedPlayer(context);
                break;
```

Docked bars, next to the other style branches:

```dart
    if (uiStyle == AppUiStyle.amoledBlack) {
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(
          height: isMobile ? 60 : 74,
          child: isMobile
              ? AmoledMobileMiniBar(
                  track: track, player: player, isDark: isDark)
              : AmoledDesktopBar(
                  track: track,
                  player: player,
                  isDark: isDark,
                  isLyricsOpen: _lyricsOverlay != null,
                  onLyricsTap: () => _toggleLyrics(context, isDark),
                  onCloseLyrics: _removeLyricsOverlay,
                ),
        ),
      );
    }

    if (uiStyle == AppUiStyle.monochrome) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          isMobile ? 8 : 12,
          0,
          isMobile ? 8 : 12,
          (widget.avoidBottomInset ? 6 : 4) + bottomInset,
        ),
        child: SizedBox(
          height: isMobile ? 58 : 74,
          child: isMobile
              ? MonochromeMobileMiniBar(
                  track: track, player: player, isDark: isDark)
              : MonochromeDesktopBar(
                  track: track,
                  player: player,
                  isDark: isDark,
                  isLyricsOpen: _lyricsOverlay != null,
                  onLyricsTap: () => _toggleLyrics(context, isDark),
                  onCloseLyrics: _removeLyricsOverlay,
                ),
        ),
      );
    }
```

### 3.4 `lib/core/services/settings_service.dart`

```dart
import '../theme/amoled_theme.dart';
import '../theme/monochrome_theme.dart';
```

Inside `_appearanceDefaults`:

```dart
        _keyCardRadius: switch (style) {
          AppUiStyle.amoledBlack => AmoledTheme.radius,
          AppUiStyle.monochrome => MonochromeTheme.radius,
          _ => 12.0,
        },
```

```dart
        _keyPlayerDesign: switch (style) {
          AppUiStyle.amoledBlack => PlayerDesign.minimal.id,
          AppUiStyle.monochrome => PlayerDesign.lyricsFocus.id,
          _ => PlayerDesign.current.id,
        },
        _keySeekbarStyle: switch (style) {
          AppUiStyle.amoledBlack => 'thin',
          AppUiStyle.monochrome => 'segmented',
          _ => 'normal',
        },
```

`_keyAccentColor: style.defaultAccent.toARGB32()` already picks up both new
defaults through 3.1. No change to `setUiStyle`, `resetStyleSection` or the
backup validators is needed.

### 3.5 `lib/features/settings/appearance_gallery.dart`

```dart
      AppUiStyle.amoledBlack => s.uiThemeAmoled,
      AppUiStyle.monochrome => s.uiThemeMonochrome,
```

Optional, for the card corner:

```dart
            final radius = BorderRadius.circular(
              style == AppUiStyle.monolith
                  ? 0
                  : style == AppUiStyle.monochrome
                      ? MonochromeTheme.radius
                      : 22,
            );
```

### 3.6 `lib/core/l10n/app_strings.dart`

```dart
  String get uiThemeAmoled => 'AMOLED Black';
  String get uiThemeMonochrome => 'Monochrome';
```

(Plain strings, matching the existing Monolith/Liquid/Night Glow/Outline Pop
entries, so no new `_t()` keys or translations are required for this stream.)

### 3.7 `lib/features/shared/theme_phase_transition.dart`

```dart
    (AppUiStyle.amoledBlack, 'AMOLED', Color(0xFF64D2FF)),
    (AppUiStyle.monochrome, 'Mono', Color(0xFFBFBFBF)),
```

## 4. Remaining exhaustive switches

Adding an enum value breaks every `switch` expression that lists all seven
cases. The compiler named these 31 sites in the scratch run. Each needs one
case; the natural value is the theme token where the switch picks geometry or
colour, and the BeatBoss/`_` value where it picks an icon or an unrelated
detail.

| File | Switch sites (line at base SHA) |
| --- | --- |
| `lib/features/app_shell.dart` | 599, 608, 617, 626, 635, 646, 655, 664, 693, 702 (nav/dock geometry and labels) |
| `lib/features/library/library_screen.dart` | 840, 851, 862 (hub radius) |
| `lib/features/lyrics/lyrics_screen.dart` | 64, 113, 138 (sheet and cover radius) |
| `lib/features/search/search_screen.dart` | 307, 477, 492, 1409 (back/search icon, field radius, cover radius) |
| `lib/features/settings/settings_screen.dart` | 3581 (settings card radius) |
| `lib/features/shared/addon_detail_screen.dart` | 365, 417, 488, 511, 658, 673 (cover radius, back/add/download icons, play button radius and icon) |
| `lib/features/shared/beatboss_motion.dart` | 18 (motion tempo: AMOLED `.84`, Monochrome `.92`) |
| `lib/features/shared/quick_pick_tile.dart` | 119 (radius: AMOLED `8.0`, Monochrome `4.0`), 180 (border: `BorderSide.none`) |
| `lib/features/shared/track_list_tile.dart` | 102 (radius: `AmoledTheme.radius`, `MonochromeTheme.radius`) |

Suggested token values for the geometry sites: `AmoledTheme.radius` /
`AmoledTheme.radiusSmall` for AMOLED, `MonochromeTheme.radius` /
`MonochromeTheme.radiusSmall` for Monochrome. Icon sites can fall through to
the existing `Icons.*` group. Motion: AMOLED quiet fade (`.84`), Monochrome
fast fade (`.92`); both respect the existing `MotionScope` reduction.

## 5. Verification

- `flutter analyze lib/core/theme/amoled_theme.dart lib/core/theme/monochrome_theme.dart lib/features/home/styles/amoled_home.dart lib/features/home/styles/monochrome_home.dart lib/features/player/styles/amoled_players.dart lib/features/player/styles/monochrome_players.dart` → 0 errors, 0 warnings. Two `info` classes only: `package:flutter/material.dart` deprecated (repo-wide under Flutter 3.50) and `cacheExtent` deprecated (same as the existing style files).
- Full `flutter analyze lib` with section 3 applied and a fallback case at each section 4 site → 0 errors.
- Not run: widget tests, goldens, screenshots, simulator or device checks, Arabic font pass. Per the owner these are P19 work; this code is unverified visually.
- `packages/audio_service_win` fails analysis in a plain checkout because CI runs a separate `flutter pub get` there. Pre-existing, unrelated to this stream.
