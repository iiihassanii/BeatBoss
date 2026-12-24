<div align="center">

<img src="assets/beatboss_readme.png" alt="BeatBoss" width="360" />

### A fast, cross-platform modular music player


<p>
  <a href="https://github.com/TheVolecitor/BeatBoss/releases"><img src="https://img.shields.io/github/v/release/TheVolecitor/BeatBoss?style=for-the-badge&color=1DB954&label=Release" alt="Latest Release" /></a>
  <a href="https://github.com/TheVolecitor/BeatBoss/stargazers"><img src="https://img.shields.io/github/stars/TheVolecitor/BeatBoss?style=for-the-badge&color=2b2d30&label=Stars" alt="GitHub Stars" /></a>
  <a href="#license"><img src="https://img.shields.io/badge/License-AGPLv3-2b2d30?style=for-the-badge" alt="License: AGPLv3" /></a>
</p>
<p>
  <img src="https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart" />
</p>
<p>
  <img src="https://img.shields.io/badge/Windows-0078D6?style=flat-square&logo=windows&logoColor=white" alt="Windows" />
  <img src="https://img.shields.io/badge/Android-3DDC84?style=flat-square&logo=android&logoColor=black" alt="Android" />
  <img src="https://img.shields.io/badge/Linux-FCC624?style=flat-square&logo=linux&logoColor=black" alt="Linux" />
  <img src="https://img.shields.io/badge/macOS-000000?style=flat-square&logo=apple&logoColor=white" alt="macOS" />
  <img src="https://img.shields.io/badge/iOS-000000?style=flat-square&logo=apple&logoColor=white" alt="iOS" />
</p>


[Features](#features) · [Getting Started](#getting-started) · [Building](#building-from-source) · [Addons](ADDONS.md) · [Plugins](PLUGINS.md)

</div>

---

## Showcase

### iOS customizations: before and after

This fork builds on [TheVolecitor's BeatBoss](https://github.com/TheVolecitor/BeatBoss). The iOS changes shown below were made in December 2026 and are on the [`visualizer-upgrades` branch](https://github.com/iiihassanii/BeatBoss/tree/visualizer-upgrades), not on `main`. The project is licensed under [AGPLv3](LICENSE); see the [visualizer's third-party notices](https://github.com/iiihassanii/BeatBoss/blob/visualizer-upgrades/assets/beatboss_visualizer_notices.txt) for bundled components.

Open any screenshot to see it at full size. These stills use demo media and include app previews and edited or cropped iPhone captures.

#### Playback and visualizer

01 · Now Playing with edge-to-edge artwork; 02 · Liquid Voice Orb and Particle Orb; 03 · 28 background styles and motion controls.

<p>
  <a href=".github/assets/beatboss-before-after/01-BeatBoss-Now-Playing.jpg"><img src=".github/assets/beatboss-before-after/01-BeatBoss-Now-Playing.jpg" alt="01: Now Playing, before and after" width="31%" /></a>
  <a href=".github/assets/beatboss-before-after/02-BeatBoss-Visualizer.jpg"><img src=".github/assets/beatboss-before-after/02-BeatBoss-Visualizer.jpg" alt="02: spectrum bars, Liquid Voice Orb, and Particle Orb" width="31%" /></a>
  <a href=".github/assets/beatboss-before-after/03-BeatBoss-Backgrounds.jpg"><img src=".github/assets/beatboss-before-after/03-BeatBoss-Backgrounds.jpg" alt="03: visualizer backgrounds and motion controls" width="31%" /></a>
</p>

#### Personalization and library

04 · Private per-song video and optional static lock-screen artwork; 05 · local playlists on Home and the iOS icon; 06 · the redesigned playlists page.

<p>
  <a href=".github/assets/beatboss-before-after/04-BeatBoss-Video-and-Lock-Screen.jpg"><img src=".github/assets/beatboss-before-after/04-BeatBoss-Video-and-Lock-Screen.jpg" alt="04: private video backdrops and optional static lock-screen artwork" width="31%" /></a>
  <a href=".github/assets/beatboss-before-after/05-BeatBoss-Home-and-Icon.jpg"><img src=".github/assets/beatboss-before-after/05-BeatBoss-Home-and-Icon.jpg" alt="05: iOS icon and playlists on Home" width="31%" /></a>
  <a href=".github/assets/beatboss-before-after/06-BeatBoss-Playlists.jpg"><img src=".github/assets/beatboss-before-after/06-BeatBoss-Playlists.jpg" alt="06: playlists page and its new menu" width="31%" /></a>
</p>

#### Playlist actions and settings

07 · Download All and Sync to Cloud; 08 · Download in the track menu; 09 · the `custom futures` settings group.

<p>
  <a href=".github/assets/beatboss-before-after/07-BeatBoss-Playlist-Detail.jpg"><img src=".github/assets/beatboss-before-after/07-BeatBoss-Playlist-Detail.jpg" alt="07: playlist detail actions, download all and sync" width="31%" /></a>
  <a href=".github/assets/beatboss-before-after/08-BeatBoss-Track-Menu.jpg"><img src=".github/assets/beatboss-before-after/08-BeatBoss-Track-Menu.jpg" alt="08: the track menu with Download" width="31%" /></a>
  <a href=".github/assets/beatboss-before-after/09-BeatBoss-Custom-Futures.jpg"><img src=".github/assets/beatboss-before-after/09-BeatBoss-Custom-Futures.jpg" alt="09: custom futures settings" width="31%" /></a>
</p>

### December 2026 iOS update: Reflect and Visualizer

- **Reflect:** The Player Design preview and portrait Now Playing use the same artwork blur and fade in Light and Dark. The Current and Classic Square previews also follow the active appearance.
- **Visualizer:** `None` is the first background option. It removes the background effect while music and the center orb keep going.

These screenshots are Flutter app renders using demo artwork and track data, not captures from an iPhone. [Source used for the iOS build on `reflect-ios-intel`](https://github.com/iiihassanii/BeatBoss/commit/37170d05573edc51c577731f189ee4108358ca51), not merged into `main`.

#### Reflect: preview (left) and Now Playing (right)

<p>
  <a href=".github/assets/Reflect-Light-Preview.png"><img src=".github/assets/Reflect-Light-Preview.png" alt="Light: Reflect preview" width="30%" /></a>
  <a href=".github/assets/Reflect-Light-Now-Playing.png"><img src=".github/assets/Reflect-Light-Now-Playing.png" alt="Light: Reflect Now Playing" width="30%" /></a>
</p>
<p>
  <a href=".github/assets/Reflect-Dark-Preview.png"><img src=".github/assets/Reflect-Dark-Preview.png" alt="Dark: Reflect preview" width="30%" /></a>
  <a href=".github/assets/Reflect-Dark-Now-Playing.png"><img src=".github/assets/Reflect-Dark-Now-Playing.png" alt="Dark: Reflect Now Playing" width="30%" /></a>
</p>

#### Visualizer: background menu (left) and None in use (right)

<p>
  <a href=".github/assets/Visualizer-Background-Menu.png"><img src=".github/assets/Visualizer-Background-Menu.png" alt="Visualizer background menu with None first" width="30%" /></a>
  <a href=".github/assets/Visualizer-None.png"><img src=".github/assets/Visualizer-None.png" alt="Visualizer orb with no background effect" width="30%" /></a>
</p>

### UI Themes & Phase Transition

https://github.com/user-attachments/assets/eaf6833e-41cd-47c8-9acd-74677dd622fb

<div align="center">
<table>
  <tr>
    <td width="50%" align="center" valign="top">
      <h4>Mobile Player (Classic)</h4>
      <img src=".github/assets/mobile-player-classic.png" alt="BeatBoss Mobile Player - Classic Theme" width="260" />
    </td>
    <td width="50%" align="center" valign="top">
      <h4>Home Screen (Liquid Glass)</h4>
      <img src=".github/assets/home-liquid-glass.png" alt="BeatBoss Home Screen - Liquid Glass Theme" width="260" />
    </td>
  </tr>
</table>
</div>

### Liquid Glass & Monolith Showcase

https://github.com/user-attachments/assets/654fd99b-052b-46f5-93e6-31b01638c7b1

### Lyrics Card Video Export

https://github.com/user-attachments/assets/cd66a78f-7180-4185-8887-45228de3f4c8

### Lyrics Card (Nullbeat Monolith)

https://github.com/user-attachments/assets/bdcf10f4-cf51-4346-abac-076870c2fc3a

> **Music & Media Credit:** All songs, audio recordings, and album artwork featured in the showcase videos and screenshots belong to their respective artists, labels, and copyright owners. Used strictly for non-commercial software demonstration; no copyright infringement is intended.

---

## Features

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>Audio Engine & Playback</h3>
      <ul>
        <li>Powered by <a href="https://github.com/ales-drnz/mpv_audio_kit"><code>mpv_audio_kit</code></a> (libmpv + FFmpeg DSP)</li>
        <li>Bit-perfect output mode and audio driver selection</li>
        <li>10-band equalizer with presets and custom bands</li>
        <li>Crossfade, gapless prefetch, and local stream caching</li>
        <li>Offline downloads with embedded metadata</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3>Discovery & Recommendations</h3>
      <ul>
        <li>Multiple recommendation sources: Last.fm, ListenBrainz, ReccoBeats, YouTube Music, Deezer, and Apple Music</li>
        <li>Song radio, artist radio, and smart autoplay</li>
        <li>ISRC-first or Title + Artist track resolving</li>
        <li>Podcast playback with custom skip intervals</li>
        <li>Word-synced and line-synced lyrics</li>
      </ul>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>Android & Desktop Extras</h3>
      <ul>
        <li>Android Auto media source (Queue, Favourites, Playlists, Downloads)</li>
        <li>4 Android home screen widgets (4x1, 2x2, 4x2, 4x3)</li>
        <li>Windows SMTC, macOS Now Playing, Linux MPRIS, and Discord RPC</li>
        <li>Dynamic album art colors, animated covers, and custom seekbar styles</li>
        <li>Compact track lists, custom fonts, and adaptive desktop/mobile layouts</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3>Library & Addons</h3>
      <ul>
        <li>Import playlists from Spotify, Apple Music, Tidal, YouTube, or CSV</li>
        <li>On-demand track resolving on playback</li>
        <li>Drag-and-drop queue reordering and listening history</li>
        <li>Extensible addon system for search, streams, lyrics, and cloud sync</li>
        <li>Full guide in <a href="ADDONS.md">ADDONS.md</a></li>
      </ul>
    </td>
  </tr>
</table>

BeatBoss supports any manifest-based addon from [Eclipse](https://eclipsemusic.app/), BitChord, etc.

---

## Getting Started

### Prerequisites

- **Flutter SDK** (3.38+ stable) and **Git**
- **Windows:** Visual Studio 2022 with the Desktop development with C++ workload
- **Android:** Android Studio with Android SDK Command-line Tools
- **Linux:** `libmpv-dev` and standard GTK/Clang build dependencies
- **macOS / iOS:** Xcode and CocoaPods

### Run Locally

```bash
git clone https://github.com/TheVolecitor/BeatBoss.git
cd BeatBoss
flutter pub get
```

Pick your target platform:

```bash
flutter run -d windows
flutter run -d android
flutter run -d linux
```

---

## Building from Source

| Platform | Command | Output Location |
| :--- | :--- | :--- |
| **Windows (.exe)** | `flutter build windows --release` | `build/windows/x64/runner/Release/` |
| **Android (.apk)** | `flutter build apk --release` | `build/app/outputs/flutter-apk/` |
| **Linux (AppImage)** | `./build_appimage.sh` | `BeatBoss-x86_64.AppImage` (bundles `libmpv`) |
| **macOS** | `flutter build macos --release` | `build/macos/Build/Products/Release/` |
| **iOS (Unsigned IPA)** | See [ios-build.yml](.github/workflows/ios-build.yml) | GitHub Actions artifact |

---

## Addon Development

BeatBoss uses a lightweight HTTP addon system so you can plug in your own search backends, stream resolvers, lyrics providers, or library sync servers without touching the app code.

Read [ADDONS.md](ADDONS.md) for server-side HTTP addons or [PLUGINS.md](PLUGINS.md) to build client-side plugins.

---

## Configuration & Privacy

- BeatBoss is open source and ships with no private API keys baked in.
- Public metadata and recommendations (YouTube Music, ReccoBeats, Deezer, MusicBrainz) work out of the box with no account needed.
- Scrobbling accounts (Last.fm, ListenBrainz) are optional and can be connected in Settings.

---

## License

Licensed under the [GNU Affero General Public License v3.0 (AGPLv3)](LICENSE). You are free to use, modify, and redistribute the software under the terms of the AGPLv3.

## Disclaimer

BeatBoss is a client-side audio player that plays local files or streams audio from user-configured addons. All media and trademarks belong to their respective owners.
