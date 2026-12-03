# Chapter 1
## INTRODUCTION AND FEATURE INVENTORY

### 1.1 Purpose of this Study

BreakTimer has no mobile counterpart. The goal of the migration is a Flutter application, Android first, that behaves exactly like the desktop application wherever the platform allows and documents every place where it cannot. Exact reproduction needs a specification that is more precise than the README or the in-repository `CLAUDE.md`, both of which summarise rather than specify (and which, as Chapter 7 shows, are partly out of date). This report is that specification. It was produced by reading every source file, every test and every configuration file; statements about behaviour cite the module they come from.

### 1.2 Product in One Paragraph

BreakTimer starts with the operating system, shows no window and sits in the tray. Every `breakFrequencySeconds` (default 28 minutes) of active use inside working hours (default Monday to Friday, 09:00 to 18:00) it starts a break. In *popup* mode a small strip appears at the top of every display, gives the user up to two minutes to start, snooze or skip, and then expands into a coloured break card over a dimmed backdrop that counts down `breakLengthSeconds` (default 2 minutes). In *notification* mode it simply posts a native notification. If the user walks away (idle or screen locked for `idleResetLengthSeconds`, default 5 minutes), BreakTimer counts that as a break and starts a fresh interval when they return.

### 1.3 Feature Inventory

**TABLE 1.1 — Feature Inventory**

| # | Feature | Where | Default |
|---|---------|-------|---------|
| F1 | Master on/off switch for breaks | `settings.breaksEnabled`, tray Enable and Disable | on |
| F2 | Break frequency (h:m:s) | `breakFrequencySeconds` | 1680 s (28 min) |
| F3 | Break length (h:m:s), popup only | `breakLengthSeconds` | 120 s |
| F4 | Break type: Popup break or Simple notification | `notificationType` | Popup |
| F5 | Custom break title and multi-line message | `breakTitle`, `breakMessage` | "Time for a break." and a three-line message |
| F6 | Smart breaks: idle or lock counts as a natural break | `idleResetEnabled`, `idleResetLengthSeconds` | on, 300 s |
| F7 | Notification when a natural break is detected | `idleResetNotification` | off |
| F8 | Snooze with length and limit (1 to 5 or no limit) | `postponeBreakEnabled`, `postponeLengthSeconds`, `postponeLimit` | on, 180 s, no limit |
| F9 | Skip a break without rescheduling it early | `skipBreakEnabled` | off |
| F10 | Immediately start breaks (no grace and countdown strip) | `immediatelyStartBreaks` | off |
| F11 | Allow ending a break early | `endBreakEnabled` | on |
| F12 | Working hours: global switch, per-day switch, multiple ranges per day, copy to other days | `workingHoursEnabled`, `workingHours<Day>` | on; Mon to Fri 09:00 to 18:00 |
| F13 | Theme: primary (background) colour and text colour, reset | `backgroundColor`, `textColor` | `#16a085`, `#ffffff` |
| F14 | Break sound (None, Gong, Blip, Bloop, Ping, Sci-fi) with preview and volume | `soundType`, `breakSoundVolume` | Gong, 100 percent |
| F15 | Backdrop behind the break card with opacity 20 to 100 percent | `showBackdrop`, `backdropOpacity` | on, 70 percent |
| F16 | Start at login | `autoLaunch` | on (set on first run) |
| F17 | macOS menu bar text: time to next break or time since last break | `trayTextEnabled`, `trayTextMode` | on, time to next break |
| F18 | Tray: status lines, Enable, Disable for 30 min, 1 h, 2 h, 4 h, rest of day or indefinitely, Start break now, Settings, About, Quit | `tray.ts`, `disableEndTime` | — |
| F19 | First-run welcome modal | `appInitialized` | — |
| F20 | Multi-display: one synchronised break window per display | `windows.ts` | — |
| F21 | Break completion tracking (at least 50 percent of length) and time since last break | `breaks.ts` | — |
| F22 | Sleep and suspension handling | `breaks.ts` tick | — |
| F23 | Auto-update (macOS and Linux install; Windows notifies) | `index.ts` | production only |
| F24 | Settings schema migrations (v1, v2) | `store.ts` | — |
| F25 | Single instance; re-launch opens Settings | `index.ts` | — |

### 1.4 What the Application Does Not Do

The following were checked and are **absent**, so they are out of scope for parity:

- No statistics, history or charts of breaks (only the in-memory "time since last break").
- No per-break exercises or images; the message is plain text (HTML tags are stripped only for the notification body).
- No keyboard shortcuts or global hotkeys.
- No command-line control. The README documents `breaktimer disable` and `breaktimer enable` on Linux, but `index.ts` ignores the arguments passed to `second-instance` and only opens Settings (see Chapter 7).
- No network use other than the GitHub release check of `electron-updater`.
- No localisation; all strings are English literals.

### 1.5 Technology Stack

**TABLE 1.2 — Technology Stack (from `package.json`)**

| Concern | Technology | Version |
|---------|-----------|---------|
| Shell | Electron | ^43.5.0 |
| Language | TypeScript | ^5.9.3 |
| UI | React, React DOM | ^19.2.8 |
| Components | shadcn/ui on Radix (checkbox, collapsible, dialog, label, popover, progress, select, separator, slider, slot, switch, tabs) | various |
| Styling | Tailwind CSS 4, tailwindcss-animate, tw-animate-css | ^4.3.3 |
| Animation | framer-motion | ^12.23.6 |
| Toasts | sonner (with next-themes) | ^2.0.6 |
| Icons | lucide-react | ^0.525.0 |
| Audio | howler | ^2.2.4 |
| Time | moment | ^2.29.4 |
| Persistence | electron-store | ^11.0.2 |
| Login item | auto-launch | ^5.0.5 |
| Updates | electron-updater, electron-log | ^6.8.9, ^5.4.4 |
| Bundlers | Webpack 5 (main), Vite 8 (renderer) | — |
| Tests | Vitest 4 | ^4.1.10 |
| Packaging | electron-builder 26 (dmg, zip, nsis, AppImage, snap, deb, rpm, tar.gz) | ^26.15.3 |
| Font | Inter 400, 500, 600, 700 (WOFF2, bundled) | — |

### 1.6 Structure of the Report

Chapter 2 describes processes, layers and dependencies. Chapter 3 follows the application from OS login to Quit. Chapter 4 specifies the scheduler exactly. Chapter 5 lists every IPC channel and the persisted schema. Chapter 6 covers every screen, control, string and animation. Chapter 7 records defects and ambiguities, and Chapter 8 the build and test gates.
