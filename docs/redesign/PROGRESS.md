# BeatBoss redesign status

Development branch: redesign/ios-integration. Base: reflect-ios-intel at 5380b577ef596d6970d4f15556a5233dcfc6ce17. No release approval. Smoke coverage does not certify an entire phase.

| Phase | Work on branch | Remaining evidence or implementation |
| --- | --- | --- |
| P00 | Compared six fork branches. Seven styles on reflect-ios-intel. | Installed device baseline |
| P01 | Three mobile ports in ee46748 | Gapless decision and device playback |
| P02 | Appearance snapshots in 5601976, 1540f8a | Interrupted import, restore, download ownership |
| P03 | Theme-aware transitions and color injection | Shared layout and typography policy |
| P04 | Real QuickPickTile and lyric rows in settings | Remaining preview controls and goldens |
| P05 | Gallery, Home layouts, shared artwork frames, menus, sheets and contrast | Check all seven across routes, overlays and text scales |
| P06 | Not started | Six new visual identities |
| P07 | Existing player design, vinyl and seekbar persistence | Eight designs, control editing and gestures |
| P08 | Home ordering, downloads, quick picks | Six configurable layouts and navigation |
| P09 | Import dialog width fix only | Core library and playlist redesign |
| P10 | Local lyric preview, draft, reset and RTL | Layouts, import/export and timing |
| P11 | Per-style visualizer preferences | Renderer options and energy profiles |
| P12 | Local-history opt-out and stale request guards | Discovery, merged search and provider tests |
| P13 | Queue sheet motion, resume patch | Queue layouts, snapshots and audio pipeline |
| P14 | Shared collection / standalone projection | Separate ownership records, retry and deletion scenarios |
| P15 | Arabic / English settings lookup | Provider and backup controls |
| P16 | System motion reduction and RTL scale origin and directional artwork controls | VoiceOver, localization and hardware feedback |
| P17 | Not started | Native integration review and hardware validation |
| P18 | Not started | Performance captures, diagnostics and energy measurement |
| P19 | Linux analysis, focused and full Flutter suites | Resolve failures and verify iOS and Android targets |

[Branch checks](https://github.com/iiihassanii/BeatBoss/actions/workflows/redesign-checks.yml). Inspect results at the exact candidate SHA before signing off. No simulator, physical iOS or Android results yet.

## P05-01 / P05-02 review checkpoint

The P01 native gate is open. The UI work is provisional. Do not treat this branch as a validated iOS build. Pending checks include T07, T08, T12 and T16, a simulator build, and physical-device audio. Last pre-pass rollback point is 1f1a4e6.

- 36d4b21 changed surface colors, sheet and menu defaults, cover shapes and touch targets. Open Advanced settings → Display & player → Card corner radius. Select a shape, cancel or apply, then compare the saved songs on Home.
- [a7972b0 Linux checks](https://github.com/iiihassanii/BeatBoss/actions/runs/52618003303) passed 269 full tests and 24 focused tests. Seven additional fixture runs produced 14 renders of Quick Picks and Home offline at 390 × 780 logical pixels, dark and light. No simulator was used. Review found unavailable glyphs in the headless font setup, a singular label defect and low-contrast accent text.
- 525d70e addressed those issues. [Recheck](https://github.com/iiihassanii/BeatBoss/actions/runs/52618730798) failed to compile the local review font helper. Converted the getter to a local function. Verify the new run and inspect the offline-home-themes artifact. The fixture substitutes Inter for unavailable system fonts.
- T02, T03, T06 remain incomplete. Review the complete Home → playlist → player path, all other routes and overlays, narrow phones, large text, RTL, VoiceOver, and playback continuity before sign-off. The fixture does not exercise full navigation.
