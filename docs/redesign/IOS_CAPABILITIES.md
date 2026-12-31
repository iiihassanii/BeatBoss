# P17-03 · CarPlay and Dynamic Island feasibility

Source review only, based on [BeatBoss aa22f8b](https://github.com/iiihassanii/BeatBoss/tree/aa22f8b89ca33e03b6d7eb8a68c024f698069ad0). Neither integration is verified on hardware.

## Shared playback foundation

[AppAudioHandler](https://github.com/iiihassanii/BeatBoss/blob/aa22f8b89ca33e03b6d7eb8a68c024f698069ad0/lib/core/services/audio_handler.dart) publishes metadata and artwork through `mpv_audio_kit`, handles next, previous and stop commands, and clears the media session. [Info.plist](https://github.com/iiihassanii/BeatBoss/blob/aa22f8b89ca33e03b6d7eb8a68c024f698069ad0/ios/Runner/Info.plist) declares background audio. Keep this handler as the single source of playback state. Verify the plugin's native metadata, elapsed time, playback rate and transport commands before adding any native handlers. See [Apple’s media session guidance](https://developer.apple.com/videos/play/wwdc2022/110338/).

## CarPlay

**Feasible subject to entitlement approval.** The [Xcode project](https://github.com/iiihassanii/BeatBoss/blob/aa22f8b89ca33e03b6d7eb8a68c024f698069ad0/ios/Runner.xcodeproj/project.pbxproj) shows no configured Runner entitlement file. Apple account approval and provisioning status are unknown. The plist lacks a CarPlay scene and [AppDelegate](https://github.com/iiihassanii/BeatBoss/blob/aa22f8b89ca33e03b6d7eb8a68c024f698069ad0/ios/Runner/AppDelegate.swift) has no CarPlay bridge.

1. Obtain the CarPlay Audio App entitlement and configure the App ID, signing profile and Runner target following [Apple’s audio integration guide](https://developer.apple.com/documentation/carplay/integrating-your-audio-app-with-carplay).
2. Register a [CarPlay template scene and delegate](https://developer.apple.com/documentation/carplay/building-your-apps-initial-carplay-interface). Handle a car-first launch before the phone UI exists. Connect to the existing player and unregister scene observers on disconnect.
3. Start with a native list of downloaded collections and singles. Pass stable IDs to the shared playback queue, then present [CPNowPlayingTemplate](https://developer.apple.com/documentation/carplay/cpnowplayingtemplate). Keep theme editing and visualizers on the phone.

## Dynamic Island

**Prioritize system Now Playing.** Check normal playback on a supported iPhone before proposing any custom activity. iOS controls the system presentation. A second player surface could duplicate controls and drift from the queue.

For a distinct, time-limited feature such as a sleep countdown, consider a separate opt-in [Live Activity](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities). Runner currently targets iOS 15 and the only other target is RunnerTests. A custom activity would need a signed WidgetKit extension, `NSSupportsLiveActivities`, shared ActivityKit attributes, and a native bridge for start, change, cancel and expiry. Gate on API availability and activity authorization. Keep the in-app timer usable on older devices and when activities are disabled. Supply Lock Screen and [compact, minimal and expanded presentations](https://developer.apple.com/documentation/widgetkit/dynamicisland). Send an end date instead of per-second Flutter updates.

## Pending validation

- **Xcode and simulators** — Verify signing, scene startup, reconnection, offline and empty lists, and older iOS fallback. No build or simulation performed.
- **Physical CarPlay** — Check cold launch with phone locked, wired and wireless reconnects, steering-wheel controls, Siri interruptions and queue continuity in a compatible vehicle or head unit.
- **Physical iPhones** — Check artwork and elapsed time across rapid skips, seek, pause, resume and stop on a Dynamic Island device. Compare Lock Screen behavior on a phone without the Island. If a timer activity ships, verify denied authorization, cancellation, expiry and stale activity cleanup.
