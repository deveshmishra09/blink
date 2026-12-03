# Chapter 8
## TESTING, BUILD AND QUALITY GATES

### 8.1 Automated Tests

The repository has three Vitest files (configured in `vite.config.mjs`, `test.include` covering renderer tests and `../main/lib/**/*.test.ts`).

**TABLE 8.1 — Existing Test Cases**

| ID | File | Case | What it proves |
|----|------|------|----------------|
| T1 | `main/lib/breaks.test.ts` | "starts immediately without waiting for the automatic scheduler" | `startBreakNow` creates break windows once, sets `havingBreak` and `startedFromTray`, and sets `breakTime` within 1 s of now |
| T2 | same | "does not count a long suspension as active time" | frequency 60 s, idle 5 s, working hours off; a 2-minute clock jump resets time since last break to 0 and reschedules exactly 60 s ahead |
| T3 | same | "detects suspension even if the machine was already locked" | the same jump with `getSystemIdleState` returning `locked` still resets |
| T4 | `renderer/components/break/break-window.test.ts` | three cases | `isPrimaryBreakWindow`: `?windowId=0` and empty search are primary; `?windowId=1` is not |
| T5 | `renderer/components/settings/working-hours-utils.test.ts` | two cases | minute and second conversions; time-of-day round trip |

Technique worth reusing in the port: `breaks.ts` accepts an injected idle monitor (`initBreaks(systemIdleMonitor)`), and the test mocks every collaborator module (`ipc`, `notifications`, `store`, `tray`, `windows`), uses fake timers and moves the system clock. The Dart engine is designed so that the same scenarios run without mocks: it is a pure function of state, settings, time and idle state (PRD 5.2).

### 8.2 Gaps in Coverage

No test covers: working-hours evaluation at boundaries, idle reset, the lock cycle, snooze limit, skip counting, the 50 percent completion rule, `endPopupBreak` rescheduling, disable timers, migrations, or any renderer flow. The PRD's parity suite (`prd/09-parity-checklist.md`) turns every row of Chapters 4, 6 and 7 into a test case.

### 8.3 Static Checks and CI

`.github/workflows/ci.yml` runs on pushes and pull requests to `master`, on Ubuntu with Node 22.13.0:

**TABLE 8.2 — CI Pipeline**

| Step | Command | Gate |
|------|---------|------|
| 1 | `npm ci` | dependencies install |
| 2 | `npm run typecheck` | `tsc --noEmit` for renderer and for `tsconfig.node.json` |
| 3 | `npm test` | Vitest |
| 4 | `npm run lint` | ESLint with `--max-warnings=0` |
| 5 | `npm run format-check` | Prettier |
| 6 | `npm run build` | Webpack main and Vite renderer |

The project's `CLAUDE.md` asks contributors to run `npm run format && npm run lint && npm run typecheck` after non-trivial changes. The Flutter equivalent in the PRD is `dart format`, `flutter analyze` (no warnings) and `flutter test`.

### 8.4 Build and Packaging

- **Main:** Webpack 5, `target: electron-main`, `ts-loader`, output `app/main/dist/main.prod.js`. Development runs `index.dev.js`, which registers `ts-node` and loads `index.ts` directly.
- **Renderer:** Vite, root `app/renderer`, base `./`, output `dist/renderer`, alias `@` to `app/renderer`, dev server on port 1212.
- **Packaging:** electron-builder with app id `com.tomjwatson.breaktimer`, ASAR, macOS universal dmg and zip (hardened runtime, notarised, `LSUIElement`), Windows NSIS (x64, unsigned), Linux AppImage, Snap (`autoStart`, native Wayland), deb, rpm and tar.gz. Tray icons are copied as extra resources. An `afterPack` script copies a pre-built `Assets.car` into the macOS bundle so the icon renders correctly on macOS 15 and later.
- **Publishing:** GitHub releases (`tom-james-watson/breaktimer-app`), Snap store for Linux.

### 8.5 Licence

BreakTimer is **GPL-3.0-or-later**, copyright 2019 Thomas James Watson. Any port that copies its code, strings or sound assets is a derivative work and must be distributed under GPL-3.0-or-later with the notice kept (see PRD Chapter 10, risk R1).
