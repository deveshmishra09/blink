# Chapter 1
## OVERVIEW, GOALS AND GROUND RULES

### 1.1 Problem

BreakTimer enforces healthy breaks on desktop computers, but phones and tablets, where many people now spend comparable screen time, have no equivalent with the same rigour: working-hours awareness, natural-break detection, bounded snoozing and a break screen that actually covers the display. The goal is an Android application that behaves like BreakTimer, built in Flutter so that iOS and desktop targets remain possible later.

### 1.2 Goals

**TABLE 1.1 — Goals**

| ID | Goal | Measure |
|----|------|---------|
| G1 | Functional parity with BreakTimer 2.1.0 for every feature in Study Table 1.1 that has an Android meaning | All rows of Chapter 9 pass |
| G2 | Identical scheduling decisions for identical inputs | The engine passes the ported scenario suite (Chapter 9, section A) driven by a simulated clock |
| G3 | Reliable background operation from boot to shutdown on Android 8.0 (API 26) to Android 16 (API 36) | Break fires on schedule after boot, after 24 h idle in Doze, and after process kill on the reference devices (NFR-2) |
| G4 | Settings compatible with the desktop schema | Same field names, enum strings, units and defaults; a desktop `settings` object can be imported unchanged (FR-SET-9) |
| G5 | Low battery cost | No wake locks, no exact alarms, no polling while the screen is off (NFR-3) |

### 1.3 Non-Goals

- iOS, Windows, macOS or Linux builds of the Flutter app (the architecture keeps them possible; Chapter 3.7).
- Features BreakTimer does not have (statistics, exercises, cloud sync, accounts, localisation beyond English).
- Reproducing desktop defects listed as **Fix** in Study Chapter 7.
- Self-update; distribution handles updates (Chapter 2, row 24).

### 1.4 Users and Primary Scenarios

1. **Knowledge worker on a tablet or phone** during working hours: wants a break every 28 minutes, never outside work, and no break while the device is locked or in a pocket.
2. **Student studying on a tablet**: uses popup breaks with a full backdrop, no skip, a snooze limit of 2.
3. **Light user**: prefers simple notifications.

### 1.5 Ground Rules for the Implementation

These rules come from `Projects/blink/CLAUDE.md` and from the user's decisions for this migration, and bind the implementation phase:

1. **Source of truth.** Behaviour is derived only from `breaktimer-app` and this documentation. The existing prototype code in `Projects/blink` (screens, `MainActivity` overlays, `BootReceiver`, working-hours helper) is **not** a reference and is **not** reused; the branch replaces it. (User decision, 2026-12-03.)
2. **Branch isolation.** All work happens on `feat/breaktimer-android-v1` in `Projects/blink`. `main` is not changed until review. `breaktimer-app` is never modified.
3. **Think before coding; simplicity first.** No speculative features or configuration. Each milestone states verifiable exit criteria (Chapter 8).
4. **Surgical changes, tests first.** Every scheduler rule lands with its test (Chapter 9 IDs referenced in test names).
5. **Never silence warnings or errors.** `flutter analyze` must report zero issues without `// ignore` comments; every fallback path logs what happened and why.
6. **No emojis** in code, comments, documentation, commit messages or plans.
7. **Commits** follow Conventional Commits and carry no co-author line unless the user approves one.
8. **Quality gate per change:** `dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test` (mirrors BreakTimer's `format && lint && typecheck`).
9. **Licence.** Decided (2026-12-03): `blink` is a derivative work of BreakTimer and is licensed GPL-3.0-or-later. The repository carries the full GPL text in `LICENSE`, keeps BreakTimer's copyright notice ("Copyright 2019 Thomas James Watson") in a `NOTICE` file and in About, and publishes its source (Chapter 10, R1).
10. **Application id.** `com.devzshx.blink` (Kotlin package `com.devzshx.blink`); custom intent actions and permissions use this prefix.
11. **Release target.** The branch produces a production-quality build ready for Google Play: signed release AAB, R8 enabled, Play policy declarations complete (Chapter 8, M7).

### 1.6 Product Naming

The product shown to users is **Blink**; every user-facing string that says "BreakTimer" in the desktop app says "Blink" in the port (for example "Blink runs in the background"). All other strings are kept verbatim (Chapter 6).

### 1.7 Success Criteria

- Chapter 9 checklist: 100 percent of "must" rows pass on the reference devices.
- Engine scenario suite: 100 percent pass, including all edge cases marked Preserve.
- No crash or ANR in a 72-hour soak test per reference device (NFR-4).
- Battery: under 1 percent per 24 h attributed to the app with the screen off (NFR-3).
