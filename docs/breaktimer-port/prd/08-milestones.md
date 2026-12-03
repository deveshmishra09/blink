# Chapter 8
## PHASED ENGINEERING MILESTONES

All work is on `feat/breaktimer-android-v1` in `Projects/blink`, cut from `main`. Each milestone ends with the gate `dart format --set-exit-if-changed . && flutter analyze && flutter test` passing with zero analyzer issues, plus the milestone's own exit criteria. Milestones are sequential; M2 and M3 may overlap once M1 is merged into the branch.

**TABLE 8.1 — Milestones**

| ID | Milestone | Scope | Exit criteria (verifiable) |
|----|-----------|-------|----------------------------|
| M0 | Branch and baseline | Create the branch; add GPL-3.0-or-later `LICENSE` and `NOTICE` (R1, decided); set application id `com.devzshx.blink`; remove the prototype code from `lib/` and `android/.../kotlin` on the branch (user decision, Chapter 1.5); set `minSdk 26`, `targetSdk 36` (raised to 37 in M3); add Inter and the ten WAV files with attribution; add the package skeleton of Chapter 3.2; copy this study and PRD into `blink/docs/breaktimer-port/`; add CI and the project status script (Chapter 11) | App builds and launches to an empty Home; licence file and attribution present; no prototype file remains |
| M1 | Domain engine | `settings.dart` with validation, `working_hours.dart`, `break_state.dart`, `break_engine.dart`, `formatting.dart`, `migrations.dart` | Chapter 9 section A passes in `flutter test` with a simulated clock; 100 percent line coverage of `domain/` |
| M2 | Engine driver and persistence | `engine_driver.dart`, `settings_repository.dart` (atomic JSON), `runtime_snapshot.dart`, `logger.dart`, disable timer | Section B passes; kill-and-restore tests on the JVM side (Robolectric) or with a fake file system |
| M3 | Service, hub and Pigeon | `BreakService`, `EngineHub`, Pigeon APIs, headless engine, `ScreenStateMonitor`, `BootReceiver`, watchdog, status notification | On a device: service survives Recents swipe; restarts after boot with `autoLaunch`; status text updates per minute; screen off stops ticks (verified in logs); section C passes |
| M4 | Settings UI and onboarding | All tabs and cards of Chapter 6.3, `TimeInput`, colour picker, working-hours editor, onboarding, permission banners, Home, About | Section D widget tests pass; golden tests of every card in light and dark themes |
| M5 | Overlay, notifications and sound | Overlay engine, strip, break card, backdrop, resize, closing, fallback notification and `BreakActivity`, notification mode, natural-break notice, `SoundPool` | Section E device flows pass on all reference devices (NFR-2); audio attributes and silent-mode behaviour decided (Q5) |
| M6 | Quick actions | QS tile, app shortcuts, `ControlReceiver`, notification actions, import and export | Section F passes |
| M7 | Hardening and release prep | 72-hour soak (NFR-4), battery measurement (NFR-3), OEM checks, Play `specialUse` justification text, store listing, privacy statement (no data leaves the device) | All NFRs measured and recorded; Chapter 9 fully green; review of the branch by the user |
| M8 | Merge | Pull request from `feat/breaktimer-android-v1` to `main` | User approval; CI green |

### 8.1 Test Strategy per Layer

**TABLE 8.2 — Test Strategy**

| Layer | Tool | What |
|-------|------|------|
| Domain | `flutter test` (pure Dart) | Every Study Chapter 4 rule and edge case, desktop log strings asserted |
| Application | `flutter test` with fake clock, fake file system and fake platform | Ordering of effects, persistence, restore |
| Kotlin | JUnit with Robolectric | Receivers, notification builders, hub routing |
| Presentation | widget and golden tests | Cards, disabled states, labels, overlay phases |
| Device | `integration_test` plus `adb` scripts | Boot, Doze (`adb shell dumpsys deviceidle force-idle`), screen off and on, lock, process kill (`adb shell am kill`), permission revoke, Android 15 restriction toggles (`adb shell am compat enable FGS_BOOT_COMPLETED_RESTRICTIONS <package>`, `FGS_SAW_RESTRICTIONS`) |

### 8.2 Definition of Done (each pull request on the branch)

1. Change traces to a requirement ID or a Chapter 9 row, named in the commit message body.
2. Tests added first and passing; analyzer clean, no `// ignore`.
3. Any fallback or timeout path logs what happened and why.
4. No emojis; Conventional Commit message; no co-author line unless approved.
