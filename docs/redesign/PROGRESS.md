# BeatBoss redesign status

Development branch: redesign/ios-integration. Base: reflect-ios-intel at 5380b577ef596d6970d4f15556a5233dcfc6ce17. No release approval. Smoke coverage does not certify an entire phase.

| Phase | Work on branch | Remaining evidence or implementation |
| --- | --- | --- |
| P00 | Compared six fork branches. Seven styles on reflect-ios-intel. | Installed device baseline |
| P01 | Three mobile ports in ee46748 | Gapless decision and device playback |
| P02 | v1 restore fixture, scope checks and profile validation | Staged migration, interruption recovery and download ownership |
| P03 | Stable IDs, shared cover, accent and lyric defaults, theme-aware transitions | Remaining layout, typography and system policies |
| P04 | Real QuickPickTile, MediaCard cover drafts and lyric rows in settings | Remaining preview controls and goldens |
| P05 | Gallery, Home layouts, shared artwork frames, menus, sheets and contrast | Check all seven across routes, overlays and text scales |
| P06 | Thirteen visual identities registered: the six missing ones now have tokens, Home compositions, players and dock bars | Visual review, cross-route coverage and per-surface polish |
| P07 | Eight Liquid portrait designs, four configurable shortcuts, five mini layouts, track swipe settings and ten seekbar styles | Further gestures, transport arrangements and cross-style integration |
| P08 | Six Home compositions, nine reorderable groups and six mobile dock options | Theme defaults, screen coverage and gesture review |
| P09 | Four library hub layouts, playlist search/sort, duplication, stats and offline filter | Bulk action validation, smart rule coverage and playlist safety |
| P10 | Local lyric imports, manual text editing and search | Translation, full timing coverage and sharing |
| P11 | Per-style visualizer preferences and four added renderers | Remaining renderer options and energy profiles |
| P12 | Local track and lyrics search, submitted providers, four song layouts, six local mixes and privacy guards | Artist and album surfaces, provider coverage |
| P13 | Four layouts, multi-select, undo and custom sleep timers | Snapshot restore coverage and audio pipeline |
| P14 | Standalone ownership, availability and retry of partial groups | Cloud-only metadata gaps, transfer priority and deletion scenarios |
| P15 | Grouped lookup, scoped reset, device-local backup exclusions | Provider management, restore and sync validation |
| P16 | Shared timing, haptic choices and targeted transparency override | Other translucent surfaces, VoiceOver, RTL and hardware feedback |
| P17 | CarPlay / Dynamic Island feasibility | Native integration review and hardware validation |
| P18 | Opt-in timing and cache page | Performance captures, diagnostics and energy measurement |
| P19 | Linux analysis, focused and full Flutter suites | Resolve failures and verify iOS and Android targets |

[Branch checks](https://github.com/iiihassanii/BeatBoss/actions/workflows/redesign-checks.yml). Inspect results at the exact candidate SHA before signing off. No simulator, physical iOS or Android results yet.


## P19 deferred verification register — 2026-12-30

The owner moved pending checks to final verification and authorized three concurrent implementation phases. Continue independent implementation. Deferred checks are open, never implicit passes. Recheck against the final candidate. Main and publishing require separate approval.

| Final task | Source | Acceptance evidence still needed |
| --- | --- | --- |
| P19-01 | P00-03/04, P03, P04 | Current macOS simulator build, real navigation and overlays, light/dark and RTL, Arabic strings, text scaling, VoiceOver and preview/applied screen pairs. Both earlier macOS attempts ran zero steps |
| P19-02 | P00-01, P02 | Identify installed IPA and source, upgrade a backed-up copy twice, interrupt and resume, compare ordered IDs, media, downloads and plugin scopes, rehearse downgrade |
| P19-02 | P01-01/02/03/04 | Physical T07/T08/T12/T16 with actual output, lock-screen metadata, route changes, timers, gapless transitions and glass taps. Reassess upstream candidate 9ceebed against final audio ownership |
| P19-02 | Cross-platform | Android build, audio and data smoke, privacy and resource regression |
| P19-03/04 | Release | Resolve or explicitly document failures, rollback rehearsal, evidence pack, explicit owner approval |

## P05-01 / P05-02 review checkpoint

The P01 native gate is open. The UI work is provisional. Do not treat this branch as a validated iOS build. Pending checks include T07, T08, T12 and T16, a simulator build, and physical-device audio. Last pre-pass rollback point is 1f1a4e6.

- 36d4b21 changed surface colors, sheet and menu defaults, cover shapes and touch targets. Open Advanced settings → Display & player → Card corner radius. Select a shape, cancel or apply, then compare the saved songs on Home.
- [a7972b0 Linux checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52618003303) passed 269 full tests and 24 focused tests. Seven additional fixture runs produced 14 renders of Quick Picks and Home offline at 390 × 780 logical pixels, dark and light. No simulator was used. Review found unavailable glyphs in the headless font setup, a singular label defect and low-contrast accent text.
- 525d70e addressed those issues. [Recheck](https://github.com/iiihassanii/BeatBoss/actions/runs/52618730798) failed to compile the local review font helper. Converted the getter to a local function. Verify the new run and inspect the offline-home-themes artifact. The fixture substitutes Inter for unavailable system fonts.
- T02, T03, T06 remain incomplete. Review the complete Home → playlist → player path, all other routes and overlays, narrow phones, large text, RTL, VoiceOver, and playback continuity before sign-off. The fixture does not exercise full navigation.

## P00-01 / P00-02 — baseline verification

- The Linux scratch directory contains BeatBoss_Redesign_Pack, not a Git checkout. The requested redesign-plan path is absent here and on the branch. Read START_HERE, AGENTS, MASTER_PROMPT, PROGRESS and phase instructions from the supplied pack, then reconciled with this ledger. No local user checkout or installed IPA was visible. No reset, stash or local source replacement.
- The branch at 69c7a421c9915accaf576a81f69f6000c6964804 is 16 first-parent steps after [ee46748](https://github.com/iiihassanii/BeatBoss/commit/ee4674801d10558b3eb9508da58cb776d5f6712d). Its parent was reflect-ios-intel at 5380b577ef596d6970d4f15556a5233dcfc6ce17. [Comparison](https://github.com/iiihassanii/BeatBoss/compare/5380b577ef596d6970d4f15556a5233dcfc6ce17...TheVolecitor:main) found upstream at 06d6cfa862293007a30dfb9fd669191e0e691b4f, 119 upstream-only and 200 fork-only commits. Merge base d3ba6a3407b6db6db440aaacc07a7b6543684d9f. No new upstream port.
- [Successful unsigned build](https://github.com/iiihassanii/BeatBoss/actions/runs/50900260168) was for 37170d05573edc51c577731f189ee4108358ca51. [Later failure](https://github.com/iiihassanii/BeatBoss/actions/runs/51313763162) at 5380b57 has no retrievable job log. Neither identifies the installed build. Runner ID com.beatboss.beatboss, deployment target iOS 15.0, package 2.0.7, mpv_audio_kit r28-0.5.3, Hive settings, seven UI style IDs, four existing PlayerDesign IDs.
- Local flutter --version, dart --version and xcodebuild -version each exited 127. [Linux CI at 69c7a42](https://github.com/iiihassanii/BeatBoss/actions/runs/52619042518) passed analysis with nonfatal warnings, 270 full tests, 24 focused tests, and 7 render cases. The 14 offline fixture images were inspected again. Arabic and Latin labels rendered and the singular count was corrected. This is not an installed app baseline.
- P00 stays open for installed build provenance, full route inventory, upgrade rehearsal and device evidence.

## P01 preliminary source checks

Compared the four complete files at 69c7a42 with ee46748. All four were byte-for-byte equivalent as GitHub text. Liquid uses opaque tap handling, both glass sheets insert Material, and the audio handler checks pending track ID and clears the pending pair on explicit queue changes. This verifies presence only. T07/T08/T12/T16 remain open. The gapless change stays deferred until the existing fixes are verified. Next independent check is a debug simulator build with no signing or release steps.

### P01-01 — T16 fixtures

Added regression cases for a 350 × 62 Liquid mini bar (Play, Next, then transparent top padding), timer sheet (15 minutes), and track menu (Play Next). They use the production controls, a fake player, and an iOS platform override. Check the Redesign checks workflow for actual results. [Native baseline](https://github.com/iiihassanii/BeatBoss/actions/runs/52619916973) is separately tracked. No physical device result.

- [First T16 run](https://github.com/iiihassanii/BeatBoss/actions/runs/52620214864) passed the timer and track menu cases. The mini-bar case opened the modal but reported a 26 px controls column and timed out. The fixture had a portrait layout constraint and a landscape test view. Pin both view and surface to 390 × 844 at 1× and sample after the transition rather than waiting for continuous artwork to settle. No production control was changed.

- [T16 Linux recheck at 03185e6](https://github.com/iiihassanii/BeatBoss/actions/runs/52620710605) passed 27 focused checks and the 273-test suite. The timer and menu mounted under transparent Material. The transport taps triggered their own commands without expanding, and the padding tap opened the expanded player. Device behavior remains pending.
- [iOS baseline attempt 1](https://github.com/iiihassanii/BeatBoss/actions/runs/52619916973/attempts/1) was cancelled after 15 minutes without an assigned runner or any build steps. Requested a retry. No Xcode result.

### P01-02 — T07 restored position

- Captured the production one-shot restore state in PendingResume. Five tests exercise A at 80 seconds, B before Play, same-ID replacement, non-matching completion, and an already open source. Explicit queue replacement and current-item removal clear the pending state. Recheck queue generation after Hive opens and request identity after both native opens before seeking. No change to the stored session schema.
- These are Dart state checks. Real player seek, metadata, and rapid queue replacement on device still need T07/T08. No additional upstream patch adopted.

- [652b27f on Linux](https://github.com/iiihassanii/BeatBoss/actions/runs/52658737844) passed analysis, 32 focused tests, 278 full tests and 7 render cases. All five T07 state checks passed. Inspection also found the direct DASH success branch skipped the pending seek. Consolidated native completion for standard files, direct DASH and DASH proxy, checked request identity after async boundaries, and added stale-open and unseekable-source checks. Verify native timing separately.
- Read-only review of [9ceebed](https://github.com/TheVolecitor/BeatBoss/commit/9ceebedee430eddc2f6d2f18cec6b32d9b50d5a4) confirms the upstream gapless path awaits session detachment and outgoing stop, then updates the session before playing. The fork has a synchronous promotion returning bool, with non-awaited start, session release and disposal. Do not transplant those awaits without a tested cancellation and ownership handoff.
- [76f89dd Linux verification](https://github.com/iiihassanii/BeatBoss/actions/runs/52659153911) passed analysis with nonfatal warnings, 34 focused tests, 280 full tests and 7 render cases. The seven restore cases exercise the state machine, including superseded requests and unavailable seek. Real decoding, native seek timing and lock-screen metadata remain unverified. Pre-resume rollback point 03185e6. No further port while the device gate is open.
- [Simulator attempt 2](https://github.com/iiihassanii/BeatBoss/actions/runs/52619916973/attempts/2) queued at 02:04 UTC on 2026-12-30 when checked. This run targets the earlier b21aa3b baseline only.

### P00-02 — persistence inventory for T01

- Preserve Hive (web hive_ce) beatboss_settings keys ui_style, accent_color, player_design, appearance_v1_<style>, downloaded_tracks, downloaded_tracks_meta, downloaded_playlists and addons_list. Player IDs are classic_square, current, reflect and vinyl. Retain server/user addon identities.
- Native beatboss_playback_session stores session with tracks (up to 200), index, positionMs and durationMs. Also reconcile local_libraries_meta, local_library_tracks, local_favorites and local_saved_albums. Account for js_plugins_box and js_plugin_storage_box in beatboss_backup v1 without logging values. No personal data inspected.
- Inventory includes 37 files under assets and ten iOS app icon sets including the primary. Preserve AGPL and attribution. Installed build and migration rehearsal still pending.

### P00-03 — offline Home baseline

Inspected all 14 [fixture renders](https://github.com/iiihassanii/BeatBoss/actions/runs/52659153911/artifacts/18203555491) at 76f89dd. All seven current styles show the saved collection with a singular song count separately from the loose track, in both appearances. Mixed-script titles are visible. The English fixture does not establish RTL layout or large-type behavior.

- [35c197d narrow RTL run](https://github.com/iiihassanii/BeatBoss/actions/runs/52660076962) found a 3 logical pixel bottom overflow in MediaCard on all seven styles at 320 × 780 and 140% text. The two Home offline rows used a fixed 205 height. Scale their caption allowance while preserving cover size and default height. Retest both brightnesses. Directionality override is separate from translation. AppStrings.supportedLanguages currently omits Arabic.

- [421ec3c retest](https://github.com/iiihassanii/BeatBoss/actions/runs/52660426591) passed 41 focused, 287 full and 14 render cases. Inspected both RTL appearances across all seven styles. No caption overflow. Monolith split the word Downloaded inside the header to fit See all. Check adaptive action placement and capture the bottom of the scrollable fixture too.
- [Simulator attempt 2](https://github.com/iiihassanii/BeatBoss/actions/runs/52619916973/attempts/2) was also cancelled after 15 minutes with zero steps. No native compilation or execution. A macOS runner for the updated branch and an iPhone are still required.

- [33de41e header test](https://github.com/iiihassanii/BeatBoss/actions/runs/52660864468) caught the action still beside a broken word. The test constrained the rendering surface but left the wider default test view. Set an explicit 1× phone view and assert MediaQuery size. Use the shelf's local width for wrapping.

- [37bfe98 Linux checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52661174589) passed analysis with nonfatal warnings, 41 focused checks, 287 full tests and 14 render cases. Inspected [42 captures](https://github.com/iiihassanii/BeatBoss/actions/runs/52661174589/artifacts/18204102273) across all seven styles in light and dark. At 390 × 780 the action sits alongside the title. At 320 × 780 RTL with 140% text the longer title remains intact, See all moves below, and the scrolled song and artist fit. The RTL fixture uses English labels and mixed-script content. Arabic localization, VoiceOver, other routes, and native devices remain open. Pre-fixture rollback point 96eb6e6.
- P00/P01 remain partial. Next native verification needs installed build identification, T01 on a backed-up upgrade fixture, a macOS simulator build for the current candidate, and physical iPhone T07/T08/T12/T16. No further upstream adoption, merge or release.

### P01-03 — T12 countdown and volume

[75836cc Linux run](https://github.com/iiihassanii/BeatBoss/actions/runs/52683102275) passed analysis with nonfatal warnings, 46 focused, 292 full and 14 render cases. Playback presence debounce previously cancelled the countdown without clearing its visible state. Five service tests with a fake audio handler verify playback changes, cancellation after volume adjustment, delayed pause with a new volume or replacement timer, and switching to end-of-track mode. Fade writes never persist. Pre-change point ea54ec8. Actual track completion, background execution, routes, crossfade and physical iPhone checks remain open. No gapless port adopted.

### P02-01 — isolated fixture scope

Owner requested P02 in parallel with pending P01 checks. P01 is still partial. Exercise real Hive and the gzip .bbdat v1 exporter/parser with disposable synthetic data only. The settings box holds active visual keys plus appearance_v1_<style> maps. Library and plugin boxes are separate from user settings. Local downloaded media paths, metadata and offline collection membership must stay on the receiving install. This rehearsal does not identify or modify an installed IPA.

- [a6cb692 fixture](https://github.com/iiihassanii/BeatBoss/actions/runs/52683485216) passed 47 focused, 293 full and 14 render cases on Linux. Two restores retained the Liquid player design and accent, independent Aurora accent, playback volume and local media file. This is a user-settings scope fixture. Library and add-on restores and interrupted migrations are separate checks.
- P02 safety review found missing maps could clear boxes and a user settings archive could overwrite add-on and device keys. Require v1, preflight selected maps before writes, and protect local playlist membership and HRIR path. This does not implement transaction recovery.

- [31574f2](https://github.com/iiihassanii/BeatBoss/actions/runs/52683891598) passed 49 focused, 295 full and 14 render cases. T15 rejected missing, non-map and bad accent settings before modifying even the first selected library. User settings did not override add-ons, downloaded playlist membership or HRIR paths. T09 owner migration, nested schema validation and interruption recovery remain open.

### P03-01 — stable style identities

Parallel P03/P04 work authorized while platform checks remain open. Keep the seven stored names unchanged, define explicit storage IDs, and resolve default accent and cover geometry on AppUiStyle. Preserve unknown outgoing appearance fields. Verify T02 with a real Hive close and reopen and reverse-order style switches. Rollback point 31574f2.

- [29e8ce1](https://github.com/iiihassanii/BeatBoss/actions/runs/52684227479) passed 50 focused, 296 full and 14 render cases. T02 confirmed seven stable IDs, cover defaults, independent overrides after closing and reopening Hive, preservation of an unknown nested profile field, and unchanged global volume. Native playback continuity and other layout tokens remain open.

### P04-01 / P04-02 / P04-03 — cover radius

Advanced settings → Display & player → Card Corner Radius. The card_radius draft uses the actual MediaCard and CoverFrame with an inert synthetic sample. Reset selects the style default without saving. Cancel discards changes and Apply stores only if the original style is still active. Exercise seven styles with both appearances and a small RTL fixture. Compare the draft and applied radius and assert that playback is untouched. Pre-preview point 29e8ce1.

- [b7edfc5](https://github.com/iiihassanii/BeatBoss/actions/runs/52684667360) exceeded the usual focused test duration. Replace blocking flush in the widget test with bounded real I/O turns and widget pumps, then assert the applied radius. P04 is the phase label. These are cover tests, not the T04 transport matrix.

- [0def9e4](https://github.com/iiihassanii/BeatBoss/actions/runs/52685039088) also stalled during the focused step. Separate simulated widget-clock changes to the radius from actual Hive I/O. Only the T02 disk test establishes persistence. The P04 widget test verifies selection, cancellation and rendered state.

- [7157e87 checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52685457672) passed 57 focused, 303 full and 21 render cases. Reviewed 21 [cover captures](https://github.com/iiihassanii/BeatBoss/actions/runs/52685457672/artifacts/18212938163). RTL titles showed missing glyphs on all seven styles despite green structural tests. Retest with the same Arabic fallback used by QuickPickTile. Narrow actions and transparency also need review.

### P04-01 — current visual setting inventory

This register covers the existing appearance_v1 keys plus the active style. Test coverage here is scoped to the stated component. Add new settings when their production consumer is implemented.

| Stored keys | Production surface | Preview status |
| --- | --- | --- |
| ui_style, accent_color | ThemeData, shell and QuickPickTile | AppearanceGallery uses the candidate style and saved accent. Full route equivalence pending |
| card_radius | MediaCard → CoverFrame | CoverChoices draft, reset, cancel and apply. Circle portraits intentionally ignore radius |
| lyrics_font_size, lyrics_dim_opacity, lyrics_centered, karaoke_lyrics | Lyric rows | LyricsAppearancePage → LyricsSample. Full player and RTL parity pending |
| player_design, player_show_bg_art, player_bg_blur, player_art_radius, player_art_shadow | Now Playing and cover | Verify each layout, background and cover against applied state |
| seekbar_style, seekbar_height, wavy_amplitude | Player progress control | Verify inert samples and real scrub behavior separately |
| mini_player_vinyl, liquid_dock_tint | Mini player and dock | T16 tests taps, not preview parity |
| visualizer_style, previous_visualizer_style | Visualizer and previous selection | Confirm all variants. Previous selection is internal state |
| visualizer_artwork_gradient, visualizer_color_strength, visualizer_backdrop_style, visualizer_plain_backdrop, visualizer_cover_palette | Visualizer colors and background | Verify fixture colors against the renderer |
| liquid_voice_orb_cover_palette, visualizer_background_bend, visualizer_orb_bend | Orb and background rendering | Verify motion samples with reduced motion and power policy |

P03 and P04 remain partial. No device or golden approval inferred from Flutter widget renders.

### P02 / P03 / P04 — joint verification at f2d6374

[Linux checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52686060780) passed analysis with nonfatal warnings, 58 focused tests, 304 full tests and 21 render cases. [All 63 images](https://github.com/iiihassanii/BeatBoss/actions/runs/52686060780/artifacts/18214575369) reviewed as contact sheets. Logs also show closed Hive cache writes during the broader suite. Investigate teardown before final sign-off.

- P02-01 (42979a9) rejected malformed active fields, nested maps, lyric sizes and alignments before selected boxes changed. T01/T15 cover synthetic data only. Continue P02-02 with staged legacy conversion and explicit download ownership.
- P03-02 (db9636b) shared lyric sizing and dim limits between persistence and the editor. T02 verified clamping, independent Liquid and Night Glow values and stale draft rejection. Arabic fallback on both production MediaCard captions restored visible glyphs. Continue layout and system policy checks.
- P04-02 (f2d6374) verified 21 cover samples across seven styles, light, dark and 320 × 640 RTL with 140% text. The Arabic title, three options and action row are visible. The 42 Home captures retained separate collection and track rows. Widget tests compared the selected and applied radius, not pixel goldens. English controls remain in the RTL fixture. Continue P04-03/04 for other controls and parity tests. P19 owns the pending device checks above.

### P02-02 / P03-03 / P04-03 — 2026-12-30

[5de1e34](https://github.com/iiihassanii/BeatBoss/actions/runs/52688941740) passed 67 focused tests and 28 render cases. Full suite reported MissingPluginException for temporary and support directories during the Player Design confirmation test. Use the test's isolated directory for these two methods. Rollback point 039d6c1.

- P02 f3e690d stages legacy visual fields only, checks before promotion and replays from the original keys. T01 reopened Hive after simulated pre- and post-promotion interruptions and skipped unknown styles. No user device data accessed.
- P03 7791839 resolves row timing from MotionScope, removes blur/glow and raises inactive line contrast when requested by the OS, with Arabic font fallback.
- P04 5de1e34 rendered the actual Lyrics editor and local selection gestures across seven styles, both appearances and small RTL. [21 lyric captures](https://github.com/iiihassanii/BeatBoss/actions/runs/52688941740/artifacts/18214308668) showed a misleading saved value of 22% under high contrast. Show the effective 82% with the system reason and keep the saved choice unchanged.

- [36f1377](https://github.com/iiihassanii/BeatBoss/actions/runs/52689508777) passed 68 focused checks including T09 shared file retention and 28 render cases. Full tests still failed on Player Design. The trace now identifies CacheStore's ten-second cleanup timer during remote demo art loading. Seed the confirmation test with a synthetic local history track and include it in focused checks. Verify real loopback download ownership after both successful and failed transfers.

- [b80e0f9](https://github.com/iiihassanii/BeatBoss/actions/runs/52702303052) passed 69 focused, 314 full and 28 render tests with local history. Reviewed [21 lyric samples](https://github.com/iiihassanii/BeatBoss/actions/runs/52689508777/artifacts/18214279180). High contrast displayed 82% and the correct reason. Other modes still showed 22% even where the renderer enforced a higher minimum.

### P02 through P05 — four concurrent phases

Owner requested four active phases and deferred platform checks to P19. Pre-pass rollback b80e0f9. Verify removal followed by independent redownload, share lyric minimums between rows and sliders, and check RTL labels, contrast and action sizes on all seven styles. Route is Advanced settings → Display & player → Lyrics.

- [8a48000 Linux checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52702959175) passed analysis with nonfatal warnings, 70 focused, 315 full and 28 render tests. [84 images generated](https://github.com/iiihassanii/BeatBoss/actions/runs/52702959175/artifacts/18220816765). Reviewed the 21 affected Lyrics settings captures as contact sheets.
- P02 (7dee59a) T09 removes a downloaded track from the saved membership while retaining unrelated pending IDs and order. A later independent download remains a single. Wider deletion and rollback coverage stays open.
- P03 (767511f) and P04 (24f485c) now resolve lyric brightness consistently. Captures show 47% for the two reference layouts and 22% for other styles with karaoke off, and 82% under high contrast. Per-word animation and full player parity still need separate review.
- P05 (8a48000) Arabic RTL labels and actions are visible on the seven 320 × 640 enlarged-text fixtures. Apply is at least 48 logical pixels tall with foreground/background contrast at least 4.5 in the tested modes. This does not enable an Arabic locale across the app. All four phases remain partial. Continue with further shared surfaces, playback previews and independent download scenarios. Hardware checks remain in P19.

## Five concurrent phases, 2026-12-30

[Linux checks at 26ae8f1](https://github.com/iiihassanii/BeatBoss/actions/runs/52704328086) passed 80 focused and 325 full tests, plus 28 + 7 render cases. Analysis treats warnings and infos as nonfatal.
- P02 8ce9a34 deduplicates physical file size and clears stale ownership on download reset. Retention through the last reference has regression coverage.
- P03 6b521dc adds theme-specific preview palettes with high contrast.
- P04 48e0ebe resets design drafts across theme changes and guards save.
- P05 26ae8f1 applies palettes and RTL action labels. Inspected 28 picker images across seven styles. Some headings appeared as blocks and early frames lacked artwork. Follow up with the bundled fonts and a settled artwork frame.
- P06 first two collection treatments are isolated for review. Neither is selectable yet. Native checks remain queued for P19.

### P06-01 collection header evidence

[78e8ca1 checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52705106732) passed 82 focused, 327 full tests and 30 + 7 rendering cases. [118 images](https://github.com/iiihassanii/BeatBoss/actions/runs/52705106732/artifacts/18222346118). Inspected all six collection images. The 390 × 844 dark and light fixtures show artwork above the AMOLED title and a heading above the grayscale Monochrome thumbnail. The 320 × 640 high-contrast RTL fixture at 1.4× wraps the Monochrome title without clipping. Play and Shuffle callbacks leave the player untouched. Rollback before candidates: 26ae8f1. Still pending applied route parity and persisted theme choices.

P05 image review found the extra fonts fixed body copy, but four English headings still rendered as blocks and covers were absent before scrolling in some modes. Use the theme title family and require a decoded image on the center card before taking the screenshot. Rollback: 78e8ca1.

### P05-03 follow-up verification

[fd0b0bc Linux run](https://github.com/iiihassanii/BeatBoss/actions/runs/52705615264) passed analysis with nonfatal warnings and infos, 82 focused, 327 full, and 30 + 7 render cases. [118 PNGs](https://github.com/iiihassanii/BeatBoss/actions/runs/52705615264/artifacts/18220983803) retained for seven days. Reviewed 28 picker captures across seven styles. English headings now read Player Design in dark and light, and the active card shows the fixture cover before scrolling. Arabic headings and selected actions are visible in the enlarged RTL fixtures after scrolling to the action. The design name Current remains English. All six collection PNGs match the reviewed 78e8ca1 images byte for byte. These are Flutter widget fixtures on Linux. Full route checks, device typography, VoiceOver and iOS native playback are outstanding. No phase signed off.

### P02–P06 implementation pass, 2026-12-30

Baseline and rollback before this batch: 413ae72. Initial checks below.
- P02-04 adds two reloads after removing an album owner when a separate single uses the same file.
- P03-03 uses the palette ink for the primary action under high contrast.
- P04-03 exposes the current preview name as a live heading.
- P05-03 localizes four picker names and their accessibility labels in the RTL fixture.
- P06-02 adds Retro Analog, Soft Touch, Cyberpunk and Soft 3D header candidates. The gallery stays at seven active styles. The six candidates are isolated from persisted settings while route integration is outstanding.

[208fc4e Linux run](https://github.com/iiihassanii/BeatBoss/actions/runs/52707236454) passed 87 focused, 332 full tests, 34 + 7 render cases. [130 images](https://github.com/iiihassanii/BeatBoss/actions/runs/52707236454/artifacts/18223345273). Reviewed 28 picker and 18 header captures. Selected RTL name now reads الغلاف الممتد. Soft Touch Latin text rendered as blocks in the fixture and Retro wrapped the enlarged title into three lines. Add Fraunces to the fixture, give the enlarged Retro title its own row, and exercise all three uncommitted RTL choices per active style. Device VoiceOver and active theme integration remain pending.

### Verification after 976e9c5 and 1cbfa7a

[Linux checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52707873977) passed 87 focused and 332 full tests plus 34 + 7 render cases. Analyzer warnings and infos nonfatal. [151 PNGs](https://github.com/iiihassanii/BeatBoss/actions/runs/52707873977/artifacts/18223650145), seven-day retention. Rollback before visual follow-up: 208fc4e.
- P02 e2b945f retained the independent file and metadata across two reloads and released it after the last owner. This does not simulate an interrupted installed-build migration.
- P03 b593f0c, P04 892e119, P05 8ec00d8 and 1cbfa7a: inspected 21 enlarged Arabic draft captures with high contrast and reduced motion on 320 × 640. Each of three alternative designs in all seven styles exposed a hit-testable Apply control without changing the saved design. All 28 selected picker captures matched the previously reviewed PNGs byte for byte. Native VoiceOver still pending.
- P06 208fc4e and 976e9c5: reviewed all 18 header captures, 390 × 844 dark and light and 320 × 640 RTL at 1.4×. Soft Touch shows the complete English title in both appearances. Enlarged Retro title now fits on one line. Play targets at least 48 logical pixels tall with contrast at least 4.5:1. These are component tests, not six selectable app themes. Remaining work includes routing and independent persistence, preview-to-applied parity and physical iOS review in P19.

### P02–P06 playlist integration in progress

Rollback: 17b12f4. Reuse appearance_v1 profiles with stable header IDs, preserving the original layout when no override exists. Add a choice sheet for populated library playlists. Preview and list use CollectionHero with the playlist's own title and cover. Verify persistence separately from UI with the Hive fixture. The six header options are not app-wide styles.

[9efe495](https://github.com/iiihassanii/BeatBoss/actions/runs/52709410900) passed 89 focused, 334 full and 35 + 7 render checks. Reviewed 12 [library images](https://github.com/iiihassanii/BeatBoss/actions/runs/52709410900/artifacts/18224295669): matched header widths, but duplicate title and actions consumed vertical space. Move transfer actions to the toolbar and leave a single visible title when a custom header is active. Extend the route fixture to light and enlarged RTL.

[8462ee6](https://github.com/iiihassanii/BeatBoss/actions/runs/52710081755) passed 91 focused, 336 full and 37 + 7 render cases. Inspected 36 [route images](https://github.com/iiihassanii/BeatBoss/actions/runs/52710081755/artifacts/18223084107). Single playlist title verified. RTL picker labels showed missing glyphs and the preview had English actions. Use PlexArabic on sheet text, translate RTL collection controls, and resolve button foreground contrast. This does not register a new app locale.

### Playlist header verification and owner priority

Owner update, 2026-12-30: leave further Arabic font work and visual sign-off until the very last design pass in P19. Keep existing RTL functionality and regression coverage. d8fdb94 and 02a3c90 were already on the branch when this priority changed.

[02a3c90 Linux CI](https://github.com/iiihassanii/BeatBoss/actions/runs/52710757478) passed 91 focused tests, 336 full tests and 37 + 7 render cases, with nonfatal analyzer warnings and infos. [188 PNGs](https://github.com/iiihassanii/BeatBoss/actions/runs/52710757478/artifacts/18225005183). Reviewed 12 light/dark picker images. All 12 applied light/dark images were unchanged from the reviewed 8462ee6 renders. Real Hive test checks isolated values across six profiles, reload and reset. Route tests use simulated writes, a local playlist with fallback artwork, and a playback spy. They check Cancel, Apply, Reset, matched widths, single title and original track order. Check cloud playlists, actual artwork, audio and VoiceOver on device before final acceptance. The picker controls headers only. Seven app themes remain active. Rollback preceding playlist integration: 17b12f4.

### P07-02 independent seekbar work

Baseline ce43ea0. Thin, Rounded, Dots and Segmented join the existing styles. The normal ID remains Classic. Preserve the legacy waveform ID as explicitly decorative peaks. There is no real amplitude input to this widget. Real waveform support remains open. The shared settings preview defers changes until Apply and keeps scrubbing local. Guard against vertical-scroll seeks and stop wave animation under reduced motion. Tests and visual verification pending. P06 full theme routing and P19 Arabic typography remain open.

[1dc209a checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52712792510) passed 95 focused, 340 full tests and 37 + 9 rendering cases. Inspected [20 seekbar images](https://github.com/iiihassanii/BeatBoss/actions/runs/52712792510/artifacts/18223464929) at 320 × 640 in light and dark. Low contrast Reset and Cancel in light mode prompted use of the resolved action color. Add read-only samples to the existing player menu and exercise popup selection without a seek.

### P07-02 verification

[81862d7 Linux run](https://github.com/iiihassanii/BeatBoss/actions/runs/52713378991) passed 97 focused tests, 342 full tests and 37 + 11 render checks. Analysis treats warnings and infos as nonfatal. [210 PNGs](https://github.com/iiihassanii/BeatBoss/actions/runs/52713378991/artifacts/18225670706). Reviewed both 320 × 740 popup fixtures and all 20 settings samples in light/dark at 320 × 640. The 10 rows display separate samples and the selected Dots check. A tap on the Segmented sample selects its menu ID. Reset and Cancel now use the contrast-adjusted color. Hive checks exercise the ten IDs with BeatBoss and Aurora, and gesture tests cover scroll rejection and clamping. UI fixtures are separate from disk tests. The popup fixture uses production entries in a test menu. Full-screen playback, device checks, other player implementations, genuine amplitude data, the eight layouts and five mini players remain open. Rollback before menu follow-up: 1dc209a. No new Arabic font work before P19.

### P07-01 Liquid portrait player

Rollback 1952954. Minimal and Cassette share a sleeve component between the player design selector and the expanded Liquid player. Preserve legacy IDs, keep landscape fallback, and reuse transport and artwork swipe callbacks. Verification pending. Other player implementations, Visualizer and Lyrics Focus remain open.

[bbcf254 Linux checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52716043520) passed 100 focused, 345 full and 37 + 13 render checks. Reviewed eight [390 × 844 portrait screenshots](https://github.com/iiihassanii/BeatBoss/actions/runs/52716043520/artifacts/18225104382). The same artwork and cassette shell render in both views. The selector lacked the live base glow. Share the gradient and check an active switch with system Reduce Motion. The live player uses a test audio service. No device audio certification.

### P07-04 switch verification

[197927f](https://github.com/iiihassanii/BeatBoss/actions/runs/52716754523) passed 100 focused, 345 full tests and 37 + 13 render cases on Linux with analyzer warnings and infos nonfatal. Inspected 8 updated [preview and live captures](https://github.com/iiihassanii/BeatBoss/actions/runs/52716754523/artifacts/18225679787) among 218 PNGs. Dark and light cards now show the shared base gradient. Cassette reels advanced during playback and stopped when paused or motion was reduced. Switching Cassette to Minimal with the test service playing retained the same track, 102-second position and zero play/next/previous calls. The tests do not establish physical playback continuity or queue integrity on a device. The selector uses sample controls and static reels. Dynamic shaders, video, other app styles and landscape parity remain open. No phase sign-off or release.

### P07-01 Visualizer and Lyrics Focus

Rollback aebd6c0. Two additional portrait Liquid choices use the existing audio visualizer and player lyric state. Settings previews use a resting renderer and sample lyrics. Test active/paused rendering, missing data, timed and untimed lines and transport isolation. Verification pending.

[2c6f19c Linux CI](https://github.com/iiihassanii/BeatBoss/actions/runs/52720156410) passed 102 focused, 347 full tests and 37 + 15 rendering cases. Reviewed eight [dark and light focus captures](https://github.com/iiihassanii/BeatBoss/actions/runs/52720156410/artifacts/18229035144). The default Particle Orb was hard to see on the light surface. Opt in to dark ink for this surface and verify stored IDs across theme switches. No other visualizer defaults changed.

### P07-01 and P07-04 focus verification

[f7638f8 Linux checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52720937455) passed 103 focused, 348 full tests and 37 + 16 render cases. Analysis treats warnings and infos as nonfatal. [226 PNGs](https://github.com/iiihassanii/BeatBoss/actions/runs/52720937455/artifacts/18228900599). Reviewed eight 390 × 844 Liquid portrait images (four selector/live pairs). Darker dots are now visible in the light Particle Orb fixture. Also reviewed the seven narrow selector captures at 320 × 640 with the new two-row layout. Tests cover isolated profile IDs, timed and plain lyric taps, loading/empty lyrics, off and resting visualizer states, and switching without issuing transport commands to the test player. Settings use sample lyrics and a resting visualizer. Native PCM, real device playback, other effects and full-screen controls across all styles remain unverified. Eight layouts are connected for Liquid portrait only. Mini players, gestures, control editing, landscape parity and physical iOS tests remain open. No release or phase sign-off.

### P07-02 mobile mini players

Rollback e82976a. Five opt-in layouts share the same strip in the picker and playback. No override preserves each theme's existing bar. Hook both the Liquid dock and mobile PlayerBar. Add persistence, narrow dock, gesture and transport tests. Verification pending.

[First run d133912](https://github.com/iiihassanii/BeatBoss/actions/runs/52732806063) failed compilation because the new test used the local artwork fixture before declaration. Move its definition above its first use and rerun.

[9242c5b](https://github.com/iiihassanii/BeatBoss/actions/runs/52733205873) compiled. Focused routing test entered _DesktopPlayerBar because the physical test view still reported desktop dimensions. The separate render step generated 247 images. Review found incomplete art frames and a missing check glyph. Set physical view dimensions, await decoded covers, use an icon, and exercise Apply and Back through Settings.

[9a29cc4](https://github.com/iiihassanii/BeatBoss/actions/runs/52750185957) passed 109 focused tests and generated [247 PNGs](https://github.com/iiihassanii/BeatBoss/actions/runs/52750185957/artifacts/18241625474). Reviewed 6 picker and 15 live strip captures. Covers now visible, titles ellipsize on narrow dock. Full suite failed at Advanced settings lookup because the new row placed it beyond the lazily built viewport. Scroll to the entry first. Require a decoded image per visible non-compact strip.

[e100fe5](https://github.com/iiihassanii/BeatBoss/actions/runs/52750993725) cleared the Advanced settings regression. A stricter App Font label hit test failed. Target the enclosing interactive ListTile and verify the font page opens. No typography changes.

### P07-02 and P07-04 mobile mini verification

[1346dff Linux run](https://github.com/iiihassanii/BeatBoss/actions/runs/52751715686) passed 109 focused tests, 354 full tests and 37 + 19 render cases. Analyzer warnings and infos are nonfatal. [247 PNGs](https://github.com/iiihassanii/BeatBoss/actions/runs/52751715686/artifacts/18241945670). All 21 mini images matched the reviewed 9a29cc4 images byte for byte. Six picker captures and 15 Liquid strip captures cover dark/light and a 212-wide narrow dock with text at 1.4×. Compact omits artwork. Long labels truncate and narrow layouts omit Next. Verified profile reload/reset across seven styles, Floating on all seven mobile PlayerBar routes, Back and Apply in Settings, and horizontal track gestures with a test player. All five designs use common controls. No app release. Outstanding: real device audio/gestures and VoiceOver, full cross-theme visual matrix, upward transition checks, gesture preferences and player control editing. Arabic typography remains deferred to P19.

### P07-03 configurable shortcuts and swipes

Rollback ddc25cd. Add four optional Liquid portrait shortcuts, isolated drafts and per-theme persistence. Horizontal swipe choice applies to Liquid artwork decks and custom mobile mini strips. Existing defaults stay in place for unconfigured themes. The gesture demo uses the artwork deck with local callbacks. Verification pending.

[e8e1af9](https://github.com/iiihassanii/BeatBoss/actions/runs/52753180759) exposed a fixture mismatch: the logical canvas was portrait but the physical test view reported landscape, leaving 26 pixels for the landscape controls. Align both to 390 × 844 for the portrait contract. Actual landscape redesign remains open.

[04be3a3](https://github.com/iiihassanii/BeatBoss/actions/runs/52753687057) passed 113 focused, 358 full and 37 + 21 rendering cases. Inspected the four [control images](https://github.com/iiihassanii/BeatBoss/actions/runs/52753687057/artifacts/18242910565). Order matches. Live frame captured before cover decode. Require actual artwork, save via the Settings route, reload and discard a reset.

### P07-03 and P07-04 verification

[fedc5b8 Linux checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52754470949) passed 113 focused, 358 full tests and 37 + 21 rendering cases. Analyzer warnings and infos nonfatal. [251 images](https://github.com/iiihassanii/BeatBoss/actions/runs/52754470949/artifacts/18242653163). Reviewed four 390 × 844 Settings and Liquid portrait captures in light and dark. Artwork loaded and Queue, Lyrics, Sleep timer, Audio info matched in both rows. Verified Settings Apply, profile reload, discarded Reset, hidden extras with play and close available, simulated reverse swipe, and reverse/off mini transport behavior. Hardware audio, other layouts, transport ordering, vertical and long-press customization remain pending. Scope of shortcut order is Liquid portrait. Horizontal policy covers its swipeable art and optional mini strips. No release or phase sign-off.

### P07–P11 parallel work · rollback f786d31

- P07-03/04 Extend shortcut order and visibility to the other six portrait players. Keep library/output or favourite actions in the same preview component. Apply swipe preference only to supported decks and optional minis.
- P08-04 Check Home queue beyond 16 cards and partial groups with explicit single downloads.
- P09-04 Check folder and track identity across a temporary Hive restart.
- P10-04 Exercise explicit zero timestamps vs untimed lyrics and selection without seeking across existing styles. Arabic typography deferred.
- P11-01 Inventory AudioVisualizerView.styles in the legacy-ID test (16 effects plus off). Check reload and Particle Orb restore. Standalone VisualizerScreen currently resolves off to orb; no change to fullscreen policy here.
- Independent regression checks ahead of handoff. CI and visual review pending. No phase closure.

### P07-04 / P09-04 follow-up

[3471bec checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52758903618) failed compilation on three missing desktop LyricsList imports. Restored those imports, added Aurora icon fixtures. P09 now captures destination order before grouping and writes folder metadata and order together. Check both drag directions and raw order, then close and reopen. Verification pending.

[2e4c0bd](https://github.com/iiihassanii/BeatBoss/actions/runs/52759356451) passed analyzer with warnings allowed. Player fixture lacked resolved add-on track ID and cache cleanup was pending. Added the nullable getter and advanced the test clock after unmount.

### P07-04 artwork follow-up

[26faefa](https://github.com/iiihassanii/BeatBoss/actions/runs/52759984946) passed 126 focused and 381 full tests plus 37 + 33 rendering cases. Previous image inspection showed fallback test glyphs in some app bars. Render the new captures with the selectable Manrope family via Settings, matching main.dart. Mornye had used a network-only widget for both blurred backdrops even for local art. Use AppArtworkImage and assert the actual blurred image loads without pumping past a cache timer. Recheck pending.

### P07–P11 evidence · 2026-12-30

[3711c61 Linux Flutter checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52760819305) passed analyzer (nonfatal warnings/infos), 126 focused tests, 381 full-suite tests, 37 + 33 render cases. [275 PNGs](https://github.com/iiihassanii/BeatBoss/actions/runs/52760819305/artifacts/18245547662). Rollback before this batch f786d31.

- P07-03/04 Reviewed 24 cross-* renders from actual Flutter widgets at 390 × 844. Six non-Liquid styles in light/dark now show readable titles and local artwork. Preview and portrait rows show Queue before Lyrics, timer before info, with fixed favourites or library/output where applicable. Mornye local blur loads. BeatBoss, Night Glow and Outline Pop still share much of the same expanded design. Style differentiation remains open.
- P08-04 Home offline queue preserved 17 singles past the 16-card display boundary and the selected index. Partially downloaded group and separate ownership covered.
- P09-04 Both drag directions preserve the target location and store a single folder ID. Folder reorder and distinct same-title tracks survived Hive restart.
- P10-04 All seven styles passed untimed vs explicit-zero seek and selection/cancel checks.
- P11-01 All 17 legacy IDs including off round-trip. Temporary Particle Orb restores previous choice. This verifies persistence only.
- Remaining gates include other layouts, real iPhone/Xcode, VoiceOver, native playback, device energy measurements and P19 Arabic font review. No phase sign-off, merge or release.

### P07–P11 follow-up · rollback f7fda5c

- P07-03 Pin the actual controls preview when vertical space allows. Tap labels to toggle. Keep a scrollable layout at large scales and on short screens.
- P08-02 Resolve Home offline cards by index beyond the first 16 in both shelves, preserving selection and full queue.
- P09-03 Disband folders in resolved display order, accounting for incomplete legacy ordering.
- P10-02 Reset selection and auto-scroll anchors on lyric source replacement for the same track.
- P11-04 Stop PCM subscriptions, detach renderers and cancel the inactivity timer when TickerMode is disabled. This scope excludes arbitrary offscreen widgets outside a disabled ticker subtree.
- Await CI and image review. No release or phase closure.

[ed5a010](https://github.com/iiihassanii/BeatBoss/actions/runs/52762193629) found two issues. A muted TickerMode can mean a deliberately frozen visible preview, so retain its static frame without PCM. Scroll to materialize the lazy timer row before tapping in compact tests.

### P07–P11 follow-up verification · 2026-12-30

[47ea5f0 Linux Flutter checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52762887091) passed analyzer with nonfatal warnings/infos, 129 focused and 385 full tests, 37 + 35 rendering cases. [277 PNG artifacts](https://github.com/iiihassanii/BeatBoss/actions/runs/52762887091/artifacts/18246036759). Inspected 20 renders, including pinned controls at 360 × 700, paused Visualizer Focus and its preview in both appearances, and both offline shelves in all seven existing styles across light and dark.

- P07-03 Timer label tap updates the pinned draft without saving settings or starting a timer.
- P08-02 Scrolled to item 17 in each shelf. The selected single starts at index 16 in the intact queue.
- P09-03 Legacy partial order and repeated IDs resolved correctly on disband and Hive reopen.
- P10-02 Ordinary player update preserves selection. Replacement lyrics clear stale indices and tapping the new line seeks correctly across seven styles.
- P11-04 Broadcast PCM listener follows disabled/enabled ticker cycles and releases on disposal. Paused preview still draws. No battery or physical-device measurements.
- Partial tasks only. iOS hardware, remaining layouts, P19 typography and other deferred gates are open. No merge or publication.

### P07–P11 next batch · rollback 39b193d

- P08-02/04 Add per-style Home download shelves: either order, one shelf or neither. Preview uses the same HomeOfflineSection with inert samples. Test Apply, persistence, ordering, and retention of files.
- P07-03 Make the mobile controls page discoverable from Settings search, including Arabic terms.
- P09-03/04 Move playlists without duplicates and remove emptied folder rows.
- P10-02 Invalidate cached line and word overlays on same-size lyric replacements. Ignore stale asynchronous results.
- P11-04 Release audio frame subscriptions on pause and buffering while retaining idle artwork.
- Verification pending. No phase completion or publication.

[8eb0d32](https://github.com/iiihassanii/BeatBoss/actions/runs/52764406739) passed 137 focused and 394 full tests with one full-suite failure: script cache needed isolated Hive initialization. Warm both offline fixtures before running the widget clock. Initial 20 Home layout images showed the second card below the fold. Fit the two-shelf preview at normal text scale, preserve full size with enlarged text.

### P07–P11 verification and P19 scheduling

[99cd2e8 Flutter Linux run](https://github.com/iiihassanii/BeatBoss/actions/runs/52765406337) already underway at owner instruction passed analyzer with warnings nonfatal, 137 focused and 395 full tests, plus 39 + 35 rendering cases. No outstanding failures in this run. [297 PNGs](https://github.com/iiihassanii/BeatBoss/actions/runs/52765406337/artifacts/18247411244). Reviewed 20 new 390 × 844 BeatBoss light and dark images showing all five download shelf choices side by side with their applied states. Both sample cards fit. Hidden removes only the tested section. Existing downloads survived. Aurora/Liquid profile round-trip passed.
- Settings search opened Player controls via Arabic keyword. Folder move and lifecycle tests passed, including pause/buffer/resume for four effect paths. Same-length provider refresh passed using offline cached conversions.
- Owner priority: record future test failures with evidence and defer their repair and targeted reruns to P19 while independent work proceeds. Keep unresolved gates open. No skipped failure counts as passing. Native iPhone, remaining themes/layouts and deferred typography still pending. No release.

### P07–P11 independent changes · rollback 0da339a

- P07-03 Optional double tap on swipeable artwork toggles favourites independently of horizontal swipes. Settings → Player controls uses the same gesture surface with isolated feedback. Default off.
- P08-02 Settings → Downloads on Home → Compact cards. Use 112 logical pixels instead of 150 for both shelves, preview and live, per style.
- P09-04 Clean up repeated saved order rows after deletion and preserve remaining shared tracks.
- P10-04 Add per-line semantics for timed seeks and selection, including dual-script labels and selection limits.
- P11-04 Disconnect audio data feeds immediately on application inactivity and resume on foreground.
- Linux Flutter and image verification pending. No phase closure.

### Plan checkpoint · 2026-12-30

[21dee1a Flutter on Linux](https://github.com/iiihassanii/BeatBoss/actions/runs/52803139994) passed analysis with warnings nonfatal, 141 focused tests, 400 full-suite tests, and 39 + 35 rendering cases. [299 render files](https://github.com/iiihassanii/BeatBoss/actions/runs/52803139994/artifacts/18262504288). Reviewed eight renders in light and dark for gesture feedback, Liquid live controls and compact downloads before/after Apply. The two gesture captures are scrolled to the bottom. Swipe chips are partly above the scroll viewport while feedback stays pinned.

| Plan | Change and evidence | Remaining scope examples |
|---|---|---|
| R02 · P07-03 | 20705b2 · Double-tap preview leaves favourites untouched. Liquid live toggles favourite with horizontal swipes off. | Other gesture mappings, playback arrangements, cross-style player layouts |
| R03 · P08-02 | aa504fd · Preview and live downloads measure 112 logical pixels in compact mode. | Six full Home layouts, navigation choices and more section types |
| R04 · P09-04 | 670ba14 · Hive restart after playlist deletion retains shared track and unrelated order. | Library variants, smart lists and bulk verification |
| R05 · P10-04 | d56e05f · Timed and untimed line actions and selection semantics checked in seven styles. | Device VoiceOver, editor and sharing checks |
| R05/R10 · P11-04 | 21dee1a · Inactive/paused/resumed PCM listener tests for bars, particleOrb, voiceOrb and pixelWater. | Device energy measurement, remaining effect families |

All five phases remain open. Work is concurrent by owner direction, pending dependencies remain gates. No new test failures in this run. P19 retains native checks, deferred typography and failure review. No main merge or release.

### P07–P11 delivery checklist · base a152782

Owner requested no new images and deferred checks. These boxes track code delivered only. They do not close acceptance gates. Mark commits [skip ci] until verification is requested. No workflow changes.

| Stage | Implemented in this batch | Remaining examples |
|---|---|---|
| P07-03 | Hold swipeable artwork for one of four existing shortcuts, or leave off. Try it in Player controls without affecting playback. | Transport arrangement and remaining inline lyrics modes |
| P08-03/04 | Settings → Start page. Save Home, Library, Search or Settings per theme. AppShell reads the choice at launch. Unknown IDs fall back to Home. | Optional-tab visibility UI and six Home layouts. The resolver supports a visible subset, currently all four are visible. |
| P09-03 | Local playlist menu → Duplicate playlist. Editable name, independent playlist records and shared audio paths. | Smart lists and library layouts |
| P10-02 | Expand repeated timestamps in embedded, provider and sidecar LRC parsing. Shift word timing and normalize line endings. | File picker, standalone TXT discovery and editor |
| P11-04 | Reduce Motion gives a static fullscreen visualizer and persistent controls. Accessible navigation keeps controls visible. | Measurements on native devices and broader performance modes |

- [x] P07 code and draft/live hold tests written.
- [x] P08 routing and profile tests written.
- [x] P09 local copy command and Hive regression tests written.
- [x] P10 parser and repeated lyric timing tests written.
- [x] P11 reduced motion changes and lifecycle test written.
- [ ] P19 run formatting, analyzer, new and existing Flutter tests. Check real app launch for all destinations, duplicate dialog and copied playlist, and hardware playback. No captures unless reauthorized.
- [ ] P19 complete the remaining device, accessibility, Arabic typography and acceptance tasks. All five phases remain open.

### Concurrent change set · base dd8fdfd · implementation only

- [x] P07-03 Settings → Player controls → Playback buttons. Standard, repeat-first and essential arrangements. Shared TransportRow keeps previous, play/pause and next in order. Live rows retain theme-specific buttons and podcast actions. The settings example uses generic icons and isolated taps. Scope is mobile portrait, with other orientations only where they share a row.
- [x] P08-01 Settings → Home layout. Added six optional compositions with different recent-music features and section sequences. Editorial, Compact, Bento, Minimal, Immersive and Dashboard use the same HomeFeature in the sample and on Home. Layout selection is per theme. The preview covers the top section only. Default keeps the existing theme route. Dashboard counts reflect actual playlists and downloaded tracks.
- [x] P09-03 Local playlists → Search playlist. Search title, artist and album by words, sort visible results by original order/title/artist/album/duration. Play the filtered order and map removal to source positions. Cloud playlists unchanged.
- [x] P10-02 Lyrics options → Import lyrics. Preview and import UTF-8 LRC or TXT up to 512 KiB. Store an app-local per-song override. Restore source removes the override, leaving the picked file untouched. Imported text uses original script.
- [x] P11-03 Fullscreen Visualizer → Lyrics. Toggle the current timed line directly over live effects per theme. Unsynced lines do not masquerade as timed lyrics.
- [ ] P19 verification deferred by owner. No checks, renders or screenshots for this set. Check compact widths, accessibility, transport and settings parity, all six Home routes including empty history, filtered removal, iOS file picker, persistence, lyric overlay and energy. Code checkboxes do not indicate acceptance. Remaining scope includes freely arranged playback controls, Home section editing, smart playlists, lyric editing and effect families. No merge or release.

### P10–P11 implementation · 2026-12-31 · base e52b8ea

- [x] P10-02 Find in lyrics searches original and displayed text, keeping source indices. Edit imported copies only and preserve timestamp and word tags. No adding or deleting lines or timing edits here.
- [x] P11-02 Register four more audio-driven scenes (Infinity Tunnel, Analog VU, Galaxy, Fluid Motion) alongside existing halo, wave, ribbon, liquid orb, particle orb and bars. Static settings preview, inactive and reduced motion paths. Analog meter is a level display, not a calibrated hardware instrument.
- [ ] Deferred to P19 by owner. No tests or images. Check performance, fallbacks and screen readers on device before sign-off.

### P07 and P08 delivery · implementation only

- [x] P08-03/04 Mobile Settings → Navigation bar. Six optional dock styles, icon and label sizes, reorder and hide Library/Search. Home and Settings stay available. Startup falls back to Home when hidden. Custom navigation keeps the mini bar separate from the Liquid collapsing dock.
- [x] P07-03 Player controls → Lyrics on artwork. Hidden, current timed line, three synced lines and full list with timed seek. Focus designs retain their own content.
- [x] P08-02 Home layout editor now includes nine section groups with visibility, drag reorder, arrow alternatives and sample preview. Applies to the six optional layouts. Fixed top feature and original theme routes remain unchanged.
- [ ] P19 check compact viewports, player gestures, navigation safe areas, data persistence and live playback. No checks or images run.

### P09-01 · Library hub layouts

- [x] Settings → Library layout. Per-theme classic grid, compact list, large artwork or minimal list, alongside the original theme layout. Grid adapts its requested columns to width and text scaling. Edit spacing, reorder and hide hub sections. Preview uses the same HubTiles with sample counts. Tune button remains available even with no visible entries.
- [ ] These layouts apply to the library hub. Inside playlists the original song rows remain. Artists, smart lists and bulk track actions are separate tasks. Preview currently shows up to four sample categories. No testing or screenshots by request.

### P12–P14 · implementation pending acceptance

- [x] P12 Local search while typing across playlists, favourites and downloads, Arabic normalization, limited typo tolerance, source filters and provider/ID merging. Remote search requires explicit submission. Keep private history off and retain local matches on provider errors.
- [x] P13 Undo for removal of one nonplaying occurrence with accessible button and swipe. Later queue mutations invalidate the undo. Removing the active track still skips. Reorder uses insertion indices.
- [x] P14 Show available/total in partial collections. Keep a member as a standalone song, or release individual ownership without deleting the collection copy.
- [ ] Deferred to P19 by owner: provider privacy and stale results, duplicate queue entries during shuffle/autoplay, actual audio position, offline retention and removal after relaunch. No tests, captures or images for this batch.

### P15–P18 · source changes only

- [x] P16-01/02 Playback settings → Motion & haptics. Per-theme timing multiplier for MotionScope callers and theme changes. Preview uses MotionPress. Shared haptic helper uses selectable strength and manual test. Global reduce motion respects stricter system choices. Transparency and whole-route audits remain open.
- [x] P15-01 Settings search grouped by current style, mixed scope and global. Direct entries for mini player, supported Liquid design, audio, logs, icon, motion and visualizer.
- [x] P17-03 [iOS capabilities](IOS_CAPABILITIES.md) describes entitlement, scene, extension and playback gaps. No CarPlay or Live Activity implementation claimed.
- [x] P18-03 Advanced settings → Performance monitor. Opt-in local sampling only while the monitor route is visible. Frame build/raster percentiles and image cache snapshot. This does not measure other routes or energy.
- [x] P12 Imported lyrics source searches local LRC/TXT for identifiable tracks in reachable collections, current track, queue and recent history. No provider submission or search history for this source.
- [ ] P19 pending: Flutter toolchain checks, actual devices, interaction and accessibility review, hardware feedback, restoration, frame profiling and all screenshot comparisons. No new checks run. No merge or release.

### Follow-up · P12–P15 · implementation only

- [x] P13 Queue header offers Classic, Floating, Compact and Artwork layouts with shared row previews. P12 Track results support Classic, Minimal, Explore Grid and Editorial with shared preview slivers. Search and queue have independent profile keys. Artist/album sections retain theme rendering.
- [x] P14 Retry partial groups using saved membership and available source metadata. A cloud-only ID with no retained source requires reopening the original collection.
- [x] P13 Timer adds 5/10/90 and custom 1–1440 minutes, optional last ten-second fade gated by bit-perfect mode. End of queue added in follow-up below.
- [x] P15 Restore defaults for Home, library/search/queue, player, lyrics, motion or all known appearance slots of the active theme. Named confirmation, no global reset or media deletion.
- [ ] Deferred: preview/live comparisons, theme switch isolation after restart, source retry and shared files, fade cancellation and interruption, reset persistence. No validation run.

### P09/P12/P13/P15 · follow-up work

- [x] P09 Local playlist statistics and offline-only filter. Counts include attached local files and registered downloads, excluding temporary streaming cache.
- [x] P13 Select upcoming occurrences, remove in one operation and undo together. Active item excluded.
- [x] P15 Account user record, private preference, token-like keys, opaque add-on settings and JS storage excluded from new exports and protected on restore. Add-ons start unchecked. Installed plugin code, provider URLs and library metadata may still contain sensitive information. This is not encrypted export. Backups with these exclusions require a compatible v2 reader.
- [x] P12 Global Private listening suppresses new player history, local searches, playback scrobbles and Discord updates, with conservative suppression for the rest of a track. Does not erase prior data or hide network requests. Local mixes use a separate opt-in and 35-day available counts. Mood requires tags, artist radio uses the same artist, weekly uses locally available tracks from familiar artists. Unavailable and ambiguous matches excluded.
- [ ] P19 pending: check filters against actual files, duplicates during autoplay, privacy transitions, disabled providers, sensitive exports and legacy round trips. Neither runtime tests nor screenshots taken for this batch.

### P15/P16 → P19 handoff · 2026-12-31

- [x] Settings or add-on exports now require v2. This prevents a v1 reader clearing omitted account and plugin data. Existing v1 imports and library-only v1 exports remain supported by design. No automatic upload.
- [x] Reduce transparency applies to the custom glass dock and Settings headers/scaffolds. Motion settings show a disabled interaction preview using MobileDock. High contrast takes priority. Original theme docks and other glass sheets need separate coverage.
- [ ] P19-01 Compare previews and live surfaces on each real style, including compact devices, large text and RTL. Arabic font tuning last. No captures performed.
- [ ] P19-02 Retest legacy v1 and new v2 exports, rejected unsupported versions, unselected scopes, private listening, queue reordering and audio, offline retention, platform builds and hardware. Run static analysis and tests before any release.
- [ ] P19-03/04 Resolve failures, rehearse rollback and obtain explicit release approval. No merge or publication.

### Five parallel changes · source only · 2026-12-31

- [x] P13-03 Sleep timer → End of queue. Gate repeat and autoplay at natural queue completion, disarm on queue replacement or radio. Pending: device playback with crossfade, interruptions, loop, autoplay and cancellation.
- [x] P13-01 Save the full queue as a named local playlist in snapshot order, retaining repeated occurrences without copying media. This is not a playback-position snapshot.
- [x] P09-03 Smart playlists: six combinable session rules for liked, downloaded, shared across playlists, outside playlists and short/long tracks.
- [x] P10-02 Shift local LRC source lines by ±100 or ±1000 ms with a live timestamp and reset. Repeated stamps and word marks move together. TXT remains text only.
- [x] P12-03 Local artist follows keyed by source and artist ID, reachable in Search. Retain names without storing artwork URLs.
- [ ] P19 checks, screenshots, device review and Arabic font pass deferred. No test or build results claimed.

### Second parallel batch · 2026-12-31 · pending P19 verification

- [x] P09-03 Smart playlists → Save as, reopen, rename and delete named rules with confirmation. Global rules, no media duplication.
- [x] P10-02 Local imported lyric drafts → Export LRC or TXT. Does not save the draft to the song or export provider overlays.
- [x] P12-02 Quick actions for search layouts via existing playback and download flows. Classic retains its regular track tile.
- [x] P13-01 Queue count and total in Track.duration seconds. Unknown durations explicitly counted.
- [x] P13-01 Queue → Saved queues. Explicit local snapshots keep occurrences and current index. Restore replaces queue and starts playback after confirmation, drops shuffle and timer, uses pending native seek where supported. Saved queue history is manual only, not automatic. Saving disabled in private listening.
- [ ] P19 include persisting rules, LRC export platform behavior, download provider restrictions, long tracks, queue restoration with duplicate tracks, failed sources, private listening, disabled seek and interruptions. No tests or visual captures during these changes. No release.

### Follow-up corrections · 2026-12-31

- [x] R04/R07 Queue totals, playlist statistics and smart length filters use Track.duration seconds even above 10,000 seconds. Unknown durations are not estimated.
- [x] R07 Automatic session snapshots retain a bounded window containing the actual playing occurrence beyond track 200. Explicit snapshots keep the entire queue. Skip automatic session reads and writes during private listening without deleting the earlier session. This does not erase already saved data or prevent all provider requests.
- [ ] P19 checks still open for queues of 199, 200, 201 and 500 items, private mode toggles, long audio, cold start and interruptions. No acceptance changes.

### Playlist selection, local search and queue controls · 2026-12-31

- [x] P09-02 Select multiple playlist occurrences from full, filtered or sorted lists, play the selection or append to queue. Current shuffle settings still apply to playback. Queue append failures retain unfinished selections.
- [x] P14-02 Search downloaded collections and individual songs by name, artist or album. Filter complete and partial groups or individual downloads, play filtered results, keep full collection membership for repair.
- [x] P10-02 Search an imported lyrics draft, navigate matching lines in either direction and edit the match while retaining source numbering.
- [x] P16-03 Queue drag handle also presents move up/down and first/last actions. Stale order changes cancel the move.
- [x] P13-01 Rename an explicit saved queue and search saved names locally. Edits retain snapshot order and position.
- [ ] P19 deferred by owner: evaluate shuffle, duplicate selections, partial download repair, RTL lyric editing, drag vs tap and VoiceOver, renamed snapshot restore. No checks, images, release or merge.

### Five parallel changes · Home, playlists, queue, downloads and backup · 2026-12-31

- [x] P08-02 Home layout → seven card groups offer carousel, grid and list with per-theme initial counts (2, 4, 6, 8, 12) and expansion. Quick Picks has adaptive grid/list options. Preview shares components with the applied shelves. Downloads keep their dedicated controls. Feature banners unchanged.
- [x] P09-03 Pin, unpin or bring local playlists to the top of pins. Store shortcuts separately from playlist and folder order.
- [x] P13-01 Reverse upcoming manual occurrences with guarded Undo. The playing item and autoplay tail stay in place. Block reversal during active transitions.
- [x] P14-02 Download views: Classic, Artwork Grid, Manager and Storage Dashboard. Per-theme draft, apply or cancel on the live layout. No sample artwork when empty. Existing transfer progress and registered file sizes only. Background work and priorities still pending.
- [x] P15-03 Recent searches and plays now have a separate opt-in checkbox on export and restore. Support older nested history, exclude legacy play_history from preference replacement. No encryption or cloud upload added.
- [ ] Deferred P19: preview parity, theme switching, folder ordering, duplicate occurrences during autoplay, offline transitions, history-only and unselected restore scopes. No tests, images, merge or release for this batch.

### Six missing identities registered and integrated · 2026-12-31

Workstream 1 (integrator) plus four parallel workstreams, integrated into one
branch state on top of `13577113`. Code is analysed, not visually approved.

- [x] P06-02 `AppUiStyle` now registers thirteen identities. The six new ones are appended after `outlinePop` with new storage ids only: `retroAnalog`, `cyberpunk`, `amoledBlack`, `monochrome`, `softTouch`, `soft3d`. Nothing was renumbered, renamed or reordered, so v1 backups, `appearance_v1_<storageId>` profile keys and `uiStyleFromString` keep their old meaning. Unknown stored values still fall back to `beatboss`.
- [x] P06-02 Each identity owns its tokens and its own surfaces: `retro_analog_theme`, `cyberpunk_theme`, `amoled_theme`, `monochrome_theme`, `soft_touch_theme`, `soft_3d_theme` (with `soft_controls.dart`), a Home composition and players per identity under `lib/features/home/styles/` and `lib/features/player/styles/`. `AppTheme` routes `shellBackground`, `sidebarBackground`, `cardBackground`, `_surfaceTheme` radius, `buildDarkTheme` and `buildLightTheme` through those files, so a theme change is one enum, not a page tree copy.
- [x] P06-02 Per-style defaults now come from the identity: accent (`defaultAccent`), cover radius, card radius, player design and seekbar style are read in `_appearanceDefaults`, so the first time a user opens a new theme it starts from that identity's geometry and every later change is stored only in that theme's profile. Library, downloads, audio, privacy and account data stay global.
- [x] P05-02 Gallery lists all thirteen with a one-line signature each, keeps the existing tap-to-preview then Apply/Cancel behaviour, and never applies on preview. `StyleRegistry` (`lib/core/theme/style_registry.dart`) records which surfaces an identity still owes; the picker disables an identity that is missing any of them, and the preview auto-cycle skips it. With this batch every identity is complete, so the gate is empty and all thirteen are selectable.
- [x] P16-01 Motion tempo per identity in `MotionScope.tempo` (Retro Analog .86, Cyberpunk 1.0, AMOLED .84, Monochrome .92, Soft Touch 1.0, Soft 3D .94), all still collapsing to zero under Reduce Motion.
- [x] P06-02 `collection_hero.dart` retinted the two pre-existing Soft Touch and Soft 3D header candidates to the new neutral palettes, so a playlist header no longer looks tinted while the app around it is neutral. Integrator choice; the tinted header is available again by reverting those two tuples.
- [x] 36 exhaustive `AppUiStyle` switches across 11 files gained arms for the six identities. Icon switches keep the neutral `Icons.*` family except Soft Touch, which takes the Cupertino family. Geometry switches use the identity's own radius tokens where the theme exposes one.
- [x] Gallery copy added for the six identities and a "still being built" label, in all eight shipped locales.
- [x] `test/redesign/theme_registration_test.dart` covers legacy id stability, round-trip decoding, unknown-value fallback, the readiness gate, gallery copy in every locale and theme building for all thirteen identities in both appearances.
- [x] P07-01 One door into Now Playing: `NowPlayingJourney` is the single entry for the mini player, a track cover, the queue and lyrics, with a 450 ms debounce so a double tap cannot stack two sheets. All thirteen identities register their expanded player in `_registerNowPlayingOpeners()`, including the six new ones, and the six new mini bars open through the same door instead of calling their sheet directly.
- [x] P16-01 Cross-tab continuity surfaces (`tab_back_scope`, `player_surface`) and the downloads, library, saved-queue and artist-follow screens take the same journey, so leaving a tab and coming back does not change what a tap on the player does.
- [x] P04-02 The theme picker can now inspect every identity in both appearances from one screen. Two AppBar buttons rebuild the tiles from the same `buildDarkTheme`/`buildLightTheme` builders the app uses; the toggle changes the preview only and never the saved appearance, and Apply still applies the style alone.
- [x] P12-02 Checked the artist and album pages that already exist rather than rebuilding them: `AddonDetailScreen` with `AddonDetailType.artist` renders artwork, bio, top tracks, the album list, playlists and local fans, and `AddonDetailType.album` renders metadata and tracks. `openArtistPage`, `openAlbumPage` and `openAlbumForTrack` reach both from track rows, the player and search, so the "artist and album pages" line in HANDOFF is already satisfied by the shipped pages.
- [ ] P12-02 The parts of that line still open need provider fields the addon contract does not expose: there is no `similar artists`, `singles` or separate `discography` field on `AddonArtist` and no service method for them, so they cannot be built from existing providers without inventing data. Closed by a provider contract change, not by app code.
- [x] P14-02 Transfer priority: downloads now go through a scheduler (`lib/core/services/transfer_scheduler.dart`) with two transfers in flight, a track the user asked for on its own ahead of a collection they started, and anything the app fetches on its own last. Within one class the oldest request starts first, a waiting transfer can be promoted to the front, and asking twice for the same track waits on one transfer instead of downloading it twice. `promoteDownload`, `queuedDownloadIds` and `queuedDownloadCount` are on `DownloadManagerService`.
- [x] P14-02 Safe retries: one track is attempted at most three times per session, the counter resets on success, a retry is refused while the same track is queued or running, and the fourth request stops with a plain message instead of failing the same way again. Copy added in all eight locales.
- [x] P14-02 A second caller for a track already transferring now gets its own completion callback with the real outcome, so a progress dialog cannot be left spinning by deduplication.
- [x] P14-02 Partial-file resume exists inside one run: the single-stream path sends `Range: bytes=<existing>-`, appends to what it already has and retries up to four times (`download_manager_native.dart`, `_downloadSingleStreamWithResume`). What it does not do is resume across restarts, because `downloadNativeFileWithResume` deletes the temp file on entry.
- [ ] P14-02 Not done: resume across app restarts (a design choice, the temp file is discarded), per-add-on transfer management, and sync across devices. The second needs an add-on contract, the third needs a server.
- [x] P11-03 Each new identity opens with the renderer that matches its composition: Analog VU Meter for Retro Analog, Infinity Tunnel for Cyberpunk, Minimal Line for AMOLED, Spectrum Bars for Monochrome, Fluid Motion for Soft Touch, Pulse Rings for Soft 3D. Stored per style like every other visual setting, so a change in one theme never touches another.
- [x] P16-01 Transport controls in Soft Touch, Soft 3D and AMOLED that were icon-only now carry tooltips, so a screen reader names shuffle, previous, next, repeat and favourite instead of announcing bare buttons. `previousLabel` and `repeatLabel` added in all eight locales.
- [x] P04-02 The picker's promises are now tested, not just implemented: `test/features/appearance_gallery_test.dart` runs the real gallery against a real `SettingsService` and checks that every identity has a slot and the last is reachable, that a tap previews without applying, that the appearance toggle never changes the saved mode, and that Apply stays disabled until the preview differs.
- [x] P08-02 All ten style Home compositions now honour the user's hidden sections, not just the shared tree: Aurora, Mornye, Monolith, Liquid and the six new identities wrap their shared sections (and Aurora's and Mornye's own chart rows) in `HomeBlockSlot`.
- [x] P08-02 The six new Home compositions honour the user's hidden sections. `HomeBlockSlot` in `home_order.dart` reads the same `HomeOrder` rule the shared tree uses, and each shared section in the six style views is wrapped in it, so hiding Charts in Home settings removes it from Retro Analog, Cyberpunk, AMOLED, Monochrome, Soft Touch and Soft 3D too. Quick Picks stays visible in Soft Touch and Soft 3D, where it is the view's own multi-line call rather than a plain section. Section order and shelf mode are still shared-tree only.
- [x] P08-02 Shelf mode and per-block item counts now reach every style composition too: `HomeBlockSlot` applies `HomeOrder.wrap`, so choosing carousel, grid or list and an item count for a block changes that block in all ten style Home views, not only the shared tree.
- [x] P08-02 Section order now reaches every style Home view. Each of the ten
  compositions keeps its own header, hero and gaps and hands its sections to
  `HomeOrderedSections` with a full nine-block map, so the saved order decides
  the sequence there too (`a4e7419`, `4628240`, `4eaacd5`, covered by
  `test/features/home_ordered_sections_test.dart`). This entry previously said
  the opposite; it was written before those three commits.
- [x] P05-02 Settings visual kit (`lib/features/settings/widgets/settings_kit.dart`): uppercase section headers, grouped rounded cards with hairline dividers, coloured icon tiles, a row that shows its current value before a chevron, a switch row, and a decorative icon tile that stays out of the screen reader. Built from `AppTheme.cardBackground` and the active `ColorScheme`, so it follows all thirteen identities and needs no per-theme copy. `test/features/settings_kit_test.dart` covers label/value/chevron, a row with no destination, the tap action, the switch, the divider count, the header casing and the decorative tile.
- [x] P05-02 Hub rows restyled to the reference pattern for the default and Mornye branches: coloured rounded icon tile, label, the current value right-aligned in muted text, and a chevron that flips with the reading direction. Section headers were already upper-cased on those paths. Every row, label, destination and search keyword is unchanged; only the arrangement moved.
- [ ] P05-02 Still to convert: the Aurora and Liquid hub branches keep their own row shapes, and the per-screen pages still use their existing hand-built rows. Applying the kit is per-group work in `settings_screen.dart` and the page files, with the pinned live preview on top of each page built from the existing production components. No option is removed and nothing from the reference screenshots that BeatBoss does not already have is added.
- [ ] Remaining P07-P16 gaps and why they stay open. P00-P04 upgrade, rollback and interrupted-migration evidence needs a real store and device. P07-P09 gestures and transport layouts need device input; the remaining Home and playlist surfaces are a larger build than this window allowed. P10-P11 translation and sharing depend on provider-supplied data and platform share channels; renderer coverage and power behaviour need a GPU and a measured device. P12-P13 artist and album pages are a feature, not a fix, and provider coverage and interruption behaviour need live providers and audio hardware. P14-P16 transfer priority, safe retries, add-on management and sync need network conditions; the VoiceOver pass needs a screen reader. None of these were started rather than shipped half-built.
- [ ] Not done, deferred to P19 by the owner: screenshots, widget and golden review, real iOS and Android device runs, Arabic font pass, playback and interruption checks. `flutter analyze lib` reports 0 errors on Flutter 3.50.4; the repo-wide `deprecated_member_use` notices and the vendored `packages/audio_service_win` errors are pre-existing. `test/features/beatboss_settings_ui_test.dart` fails at the base commit too (three tests plus a load error), so it is not evidence either way. No merge to main, no publish, no signing or billing change.

## Safe mode and redacted add-on errors · 2026-12-31

- [x] P15-02 Safe mode exists. One global switch (`safe_mode` in `SettingsService`, not per style, because it is a recovery state) at the top of the add-ons list. While it is on, `AddonService` rejects every request in a Dio interceptor, so no endpoint can forget the guard, device-side add-on handlers stop being asked, and `RecommendationService.sourceEnabled` is false so no recommendation provider is contacted either. The app keeps working on the local library; playback falls back to local files because a stream URL cannot be fetched.
- [x] P15-02 Add-on error logging is redacted. `AddonService.redactedError` logs the method, host, path and status only: add-on settings travel as query parameters, so a raw exception could carry a token into the log. All eighteen add-on error logs use it.
- [x] P15-02 Copy for the switch in all eight shipped locales, worded to match what the code does (add-on and recommendation servers).
- [x] `test/features/safe_mode_test.dart`: the switch is off by default, survives a restart, is read by the add-on router, and a redacted error keeps the host, path and status while dropping the query string. `flutter analyze lib` reports 0 errors; this test, `media_server_addons_test.dart` and `home_ordered_sections_test.dart` pass.
- [ ] P15-02 Still open: provider order and compatibility are unchanged by this, and safe mode has no automatic trigger (the app does not enter it by itself after repeated failures). Lyrics fetches and Discord are not gated by it yet.

## Offscreen work stops, and bulk downloads stop duplicating · 2026-12-31

- [x] P11-04 The visualizer already stopped: it drops its PCM feed and level timers and renders nothing when the route is covered or the app is backgrounded (`audio_visualizer_layer.dart`). The animated video cover did not: `AnimatedArtworkScope` played whenever the track was playing, so a covered route, a disabled ticker or a backgrounded app kept decoding frames. It now observes the app lifecycle, reads `TickerMode` and route visibility in `didChangeDependencies`, and only plays and starts while it is actually on screen.
- [ ] P11-04 The video-cover change has no automated test: it needs a platform video controller, which the Linux test host does not provide. It is analysed only (`flutter analyze lib` reports 0 errors). Everything else in P11-04 keeps its earlier evidence.
- [x] P09-04 A bulk action over a partly downloaded playlist no longer re-fetches what is already on disk. `downloadTrack` returns success without a transfer when the track is registered and its file exists, and still records the individual owner when that is what was asked for. This is the "bulk actions do not duplicate media" rule: the same file is reused, not copied or fetched twice. A deleted file still re-downloads, because the check is the file, not the record.
- [x] P09-04 `test/features/bulk_download_test.dart` proves it: a registered track whose file exists is not transferred (the stream URL is unreachable, so a transfer would fail), the file is untouched, the individual owner is recorded, and no retry is spent. `playlist_download_test.dart` and `playlist_order_test.dart` still pass.
- [ ] P09-04 Still open: the visual check of a bulk action over a playlist on a device, and the queue-side duplication rule during autoplay, both deferred to P19.

## Six lyric text styles · 2026-12-31

- [x] P10-01 Six lyric text styles exist as one enum (`lib/core/models/lyrics_text_style.dart`): plain, editorial, karaoke, mono, sleeve, large. A style owns typeface, weight ramp, line height, letter spacing, how much dimmer the other lines are, the active line's paint-only scale, and whether words animate. Size, brightness and alignment stay the user's own settings and apply on top, so choosing a style never silently moves a slider.
- [x] P10-01 Every style names an Arabic companion, because none of the Latin families carry Arabic glyphs: PlexArabic for plain, karaoke, mono and sleeve, NotoNaskhArabic for editorial and large print. Only families already registered in `pubspec.yaml` are used (JetBrainsMono is on disk but unregistered, so it is not referenced).
- [x] P10-01 Mono marks the current line with a drawn triangle icon rather than a character, the same rule that fixed the missing-glyph box on the Monochrome Home strip.
- [x] P10-01 Each identity opens with the style that matches its composition (Mornye editorial, Liquid and Soft Touch karaoke, Cyberpunk and Monochrome mono, Retro Analog sleeve, everything else plain), stored per theme like the other visual settings. Unknown or missing values fall back to plain.
- [x] P10-01 Settings > Lyrics has a Text style row above the size slider, with the page's pinned sample following the choice, and a picker that shows all six in their own typefaces. The karaoke switch says when the chosen style does not animate words.
- [x] P10-01 `test/features/lyrics_text_style_test.dart`: every style names a typeface and an Arabic companion, the six do not collapse into one family, only karaoke animates, unknown values fall back to plain, a choice survives a theme round trip and a restart, and the page shows and stores the chosen style.
- [x] P10-01 The pinned sample now follows the theme surface instead of a fixed black, which is what made a hard black block appear inside the themed card on dark identities.
- [ ] P10-01 Not done: the styles are not yet applied inside the reference lyric layouts' own type rules beyond the shared row, and no device review has happened. Previews are harness renders at 390 x 844.
- [ ] P10-02/03 Lyrics translation is parked by the owner (Telegram 320827911, 2026-12-31: not now, possibly later). No translation field exists on `LyricLine`, no add-on in the contract supplies one and there is no translation service, so it needs a source decision before any code.
- [x] P10-01 Fixed while reviewing the karaoke render: on Liquid the glass capsule wrapped a full-width row, so with centring on the active line sat at the left edge and the capsule's corner cut the accent bar. The capsule now hugs the line and is itself centred, and the accent bar is inset from the rounded edge with room before the text.
- [x] `test/features/beatboss_karaoke_test.dart` asserted a settings header that the settings restyle renamed; it now checks the current title ("Visualizer & artwork"). That test had been failing since 9c24791, not because of the lyric styles.

## Safe-mode offer, and the card-radius dialog on the kit · 2026-12-31

- [x] P15-02 Safe mode now has a trigger, and it is an offer rather than a switch. `AddonService` counts consecutive failed requests in its interceptor and clears the run on any success; at three, the add-ons screen shows a banner that offers safe mode, with "Not now" to dismiss it for the session. Turning it on is still the owner's action, and an app that puts itself into a recovery state is its own surprise.
- [x] P15-02 Copy for the offer in all eight shipped locales.
- [x] `test/features/safe_mode_test.dart` covers the threshold (two failures are noise), the dismissal staying down, a success clearing the run, and no offer while safe mode is already on.
- [x] P05-02 The card-radius dialog's three options sit in a kit card now, keeping their own cover thumbnails because those are what show the radius. Rendered and inspected; the P04 cover draft/apply/reset test still passes.
- [ ] P15-02 Still open, and needing a product decision rather than code: provider ORDER. Search today asks one active add-on at a time through a picker, so an order only means something if search fans out across several providers and merges results, which changes what a search does. Compatibility and fallback are already shipped (primary resolve method with its ISRС / title+artist choice in Settings).
- [ ] P05-02 Left hand-built on purpose: the add-on install dialog (a form with a URL field and validation) and the logs screen (a scrolling log viewer). Neither is a settings list, so kit rows would be the wrong shape for them.

## First device run: what the phone found · 2026-12-31

- [x] P14-02 A saved download folder that can no longer be written (an older install's container, or a picker folder whose access lapsed) failed every track with "could not write to the download folder". `resolveWritableDownloadLocation` now proves the folder with a real write and falls back to the app's own folder, saving that choice, instead of failing the whole batch. The failure stage is also honest now: a missing temp file is a transfer failure, not a storage one, which is what sent the first report down the wrong path.
- [x] P09-02 The playlist row's overflow menu has a Download All action, opening the same batch dialog the playlist header uses.
- [x] P09-01 The playlist header only shows a total length when every track's length is known. A local playlist with no duration metadata advertised "13 songs · 1 min", which is a wrong number rather than an unknown one.
- [x] P08-03 The Liquid dock stack sits 8 points lower: the padding under it left a strip of content visible beneath the bar on the device.
- [x] P10-01 The Lyrics appearance page builds all its rows (a handful) instead of lazily, and the high-contrast row shows the brightness actually in use ("On · 82%") rather than just "On".
- [ ] Open from the same device run, not yet fixed: the glass behind the mini player and dock shows the covers behind them as large soft blocks, which is the glass sampling the backdrop rather than a fault; and the playlist thumbnails are 2x2 collages whose black background reads as heavy borders. Both are visible in the user's screenshot and need his word on whether to change them.


## 2027-01-01 · UI review follow-up from 1e77874

- P07 Mobile settings and search now offer Player Design across styles. Non-Liquid previews reuse DesignNowPlaying with a display-only track, no playback subscriptions and no dynamic artwork palette. The shared portrait player uses FocusPanel for real lyric lines and the selected visualizer, the configured shortcut row, repeat, gestures and cover lyrics. Reset restores the theme design ID as well as clearing the override.
- P04 Theme gallery now offers an interactive sample with Quick Picks, library cards and a mini strip using saved profile preferences. For theme-native mini bars the sample explicitly shows Floating. It is a component preview, not a full navigation session.
- P08/P16 Updated default phone navigation, contrast, selected indicators and opaque alternatives. Tinted the Liquid dock backdrop. Review against the phone report above.
- P09 Playlist and folder thumbnails use a single clipped local/remote artwork mosaic with distinct cover paths and shared decode sizing.
- P05 Localized four new Home compositions and constrained long titles and counters. Retro and Cyberpunk open the common player journey.
- P19 pending. No analyzer, tests, screenshots, or physical device checks in this batch. Verify preview isolation, focus playback, small-screen layouts and large text, Arabic and RTL, navigation, on-device cover paths and Liquid backdrop. The supplied social posts were not visually available. No merge or publication.


### P07-03 · Lyrics Focus follow-up · 2027-01-01

- Viewed the Chroma and OCHORD references in local Chrome (https://x.com/ktechna/status/2135767648751227367 and https://x.com/aajib_mohammad/status/2138248444179546501). No reference assets included.
- Now Playing → Lyrics Focus and its shared preview prioritize the current timed line. Reserve space using scaled type, limit the previous line to one row when it fits, and dim it less aggressively in high contrast. Added Arabic sample lyrics. Untimed lyrics remain scrollable.
- P19 pending. Flutter unavailable here. Check compact phones, Arabic, large text, transitions between the first two lines and tap-to-seek on device. No app screenshots or release.


### P07-04 · extend Current artwork and move Lyrics Focus metadata above the text · 2027-01-01

- Shared player and Settings → Player Design preview use edge-to-edge art fading into the playback surface for Current. High contrast and reduced transparency skip the fade. Lyrics Focus has a small sleeve and title above the lyrics. Liquid retains its native layout. Check compact screens, swipe gestures and missing art.
- P19 pending. Flutter unavailable here. App screenshots and tests deferred by request. No release.


### P15-04 · adapt mobile artist and album headers to theme contrast · 2027-01-01

- Search → artist, album or playlist. Blend the hero into the theme canvas, render album credits and artist track count, and use themed actions. Liquid groups Add and Download in a glass menu. Reduced transparency and high contrast retain direct buttons and solid surfaces. Monolith retains the compact header. Verify RTL, long titles and artwork errors.
- P19 pending. Flutter unavailable here. App screenshots and tests deferred by request. No release.


### P09-04 · preview all six playlist headers with real artwork · 2027-01-01

- Library → playlist → Playlist header. Each choice renders the same header as the pinned preview and live view. Arabic labels, non-interactive preview controls, selected semantics and responsive columns. AMOLED uses full-width art fading into a contrast-safe caption with opaque fallback. Check thumbnail scaling, RTL, selection, cancel and per-theme restore.
- P19 pending. Flutter unavailable here. App screenshots and tests deferred by request. No release.
