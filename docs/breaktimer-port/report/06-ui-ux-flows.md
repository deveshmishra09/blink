# Chapter 6
## USER INTERFACE AND INTERACTION FLOWS

### 6.1 Surfaces

BreakTimer has four user-facing surfaces: the **tray** (always present), the **Settings window** (on demand), the **break windows** (popup mode) and **native notifications**. The Settings window follows the operating system's light or dark appearance through `prefers-color-scheme` (shadcn CSS variables in `index.css`); break windows use only the user's two theme colours. All text uses the bundled Inter font.

### 6.2 Settings Window

The window has a header ("Settings", plus an outline **Save** button visible only while the draft differs from the saved settings, compared with `JSON.stringify`) and four tabs. Edits change a local draft only; nothing applies until Save, which sends `SETTINGS_SET`, shows a toast "Settings saved" and makes the draft the new baseline. Closing the window with unsaved changes discards them without a prompt.

**TABLE 6.1 — Settings Tabs and Cards**

| Tab | Cards (in order) | Visibility |
|-----|-----------------|-----------|
| General | Breaks, Smart Breaks, Snooze, Skip, Advanced | always |
| Working Hours | Working Hours (switch in the card header) | always |
| Customization | Theme, Audio, Backdrop | always |
| System | Start at login; Menu Bar Text | hidden when running as a Snap; Menu Bar Text only on macOS |

**TABLE 6.2 — Controls, Labels and Enablement Rules**

| Card | Control | Label or text | Bound field | Disabled when |
|------|---------|---------------|-------------|---------------|
| Breaks | header switch | "Breaks" | `breaksEnabled` | never |
| Breaks | select | "Type": "Popup break", "Simple notification" | `notificationType` | breaks off |
| Breaks | time input h:m:s | "Frequency" | `breakFrequencySeconds` | breaks off |
| Breaks | time input h:m:s | "Length" | `breakLengthSeconds` | breaks off, or type is not Popup |
| Breaks | text input | "Title" | `breakTitle` | breaks off |
| Breaks | 3-row textarea, placeholder "Enter your break message..." | "Message" | `breakMessage` | breaks off |
| Smart Breaks | header switch; helper "Automatically detect natural breaks and reset the break timer." | — | `idleResetEnabled` | never |
| Smart Breaks | time input h:m:s | "Minimum idle time" | `idleResetLengthSeconds` | Smart Breaks off |
| Smart Breaks | switch | "Show notification when break automatically detected" | `idleResetNotification` | Smart Breaks off |
| Snooze | header switch; helper "Snoozing allows you to postpone breaks when busy." | shown on only if enabled and not immediate | `postponeBreakEnabled` | immediate start on |
| Snooze | time input h:m:s | "Length" | `postponeLengthSeconds` | snooze off or immediate start on |
| Snooze | select: 1, 2, 3, 4, 5, "No limit" (0) | "Limit" | `postponeLimit` | snooze off or immediate start on |
| Skip | header switch; helper "Allow skipping breaks entirely without rescheduling them." | shown on only if enabled and not immediate | `skipBreakEnabled` | immediate start on |
| Advanced | switch | "Immediately start breaks" | `immediatelyStartBreaks` | type is not Popup |
| Advanced | switch | "Allow ending break early" | `endBreakEnabled` | never |
| Working Hours | header switch; helper "Only show breaks during your configured work schedule." | — | `workingHoursEnabled` | breaks off |
| Working Hours | per day: switch plus day name, then ranges | "Monday" to "Sunday" | `workingHours<Day>` | Working Hours off |
| Theme | colour picker | "Primary color" | `backgroundColor` | never |
| Theme | colour picker | "Text color" | `textColor` | never |
| Theme | button | "Reset" (sets `#ffffff`, `#16a085` and backdrop opacity 0.7) | three fields | never |
| Audio | select plus play button (hidden for None) | "Break sound": None, Gong, Blip, Bloop, Ping, Sci-fi | `soundType` | never |
| Audio | slider 0 to 1, step 0.01, labels 0%, value, 100% | "Break sound volume" | `breakSoundVolume` | never |
| Backdrop | header switch; helper "Show a colored overlay behind break windows to limit distractions." | — | `showBackdrop` | type is not Popup |
| Backdrop | slider 0.2 to 1, step 0.05, labels 20%, value, 100% | "Opacity" | `backdropOpacity` | backdrop off |
| Start at login | header switch; helper "Automatically start BreakTimer when you log into your computer." | — | `autoLaunch` | never |
| Menu Bar Text | header switch; helper "Show timing information next to the menu bar icon." | — | `trayTextEnabled` | never |
| Menu Bar Text | select | "Text": "Time to next break", "Time since last break" | `trayTextMode` | text off |

The Theme card is itself a live preview: its background and text use the draft colours. The sound preview plays the *start* sound at the draft volume through the normal sound path.

### 6.3 Working-Hours Editor

- Each enabled day lists its ranges as "HH:MM to HH:MM" with minute-precision time inputs.
- The first range has a **+** button (adds another 09:00 to 18:00 range) and a **copy** button (tooltip "Copy to other days") that opens a popover "Copy ranges to:" with seven checkboxes (the current day checked and disabled) and an **Apply** button (disabled until a day is chosen). Apply copies the day's `enabled` flag and ranges to the chosen days.
- Other ranges have an **X** remove button. The last range cannot be removed.
- **Validation:** if a new start is at or after the end, the range becomes `start` to `start + 30 min`; if a new end is at or before the start, the change is ignored. Overlapping ranges are allowed (the check uses "any range matches").
- A disabled day hides its ranges.

### 6.4 Time Input Behaviour

`TimeInput` is a segmented hh, mm (and ss for "seconds" precision) control with unit suffixes h, m, s. Behaviour: digits only, two characters per segment, auto-advance after two digits, `:` jumps to the next segment, Backspace in an empty segment jumps back, Arrow Up and Down cycle with wrap (hours 0 to 23, minutes and seconds 0 to 59), focus selects the segment, blur pads to two digits. Typed values are clamped to 0 to 86399 seconds; arrow cycling clamps per segment. The maximum configurable duration is therefore 23:59:59 and the minimum is 0 (which the scheduler turns into 1 s for frequency and idle time).

### 6.5 Welcome Modal

Shown over Settings when `appInitialized` is false. It cannot be dismissed by clicking outside or with Escape and has no close button. Title "BreakTimer runs in the background", text "The app can be accessed via your system tray.", full-width button "Understood, let's go!", which sets `appInitialized`.

### 6.6 Break Windows

**TABLE 6.3 — Strip Geometry**

| Buttons shown | Width |
|--------------|-------|
| Start only | 450 px |
| Start and one of Snooze or Skip | 500 px |
| Start, Snooze and Skip | 570 px |

The strip is 80 px tall, centred horizontally, 50 px below the top of each display. Note: the button count used for width ignores the snooze limit and `immediatelyStartBreaks`, so the strip can be wider than its visible buttons.

**TABLE 6.4 — Strip Content**

| Element | Grace (0 to 60 s) | Countdown (60 to 120 s) |
|---------|------------------|------------------------|
| Heading | "Start your break when ready..." | "Break starting in Ns..." |
| Subtitle (if known) | "Xh Ym since last break", "Xm since last break" or "Less than 1m since last break" | same |
| Background | `backgroundColor`, rounded corners | plus a left-to-right fill of `textColor` at 15 percent opacity showing countdown progress |
| Buttons | outline, transparent: Start, Snooze, Skip (Table 4.3 rules) | same |
| Entry animation | opacity 0 to 1, scale 0.9 to 1, y 10 to 0, 0.3 s | — |

**TABLE 6.5 — Break Card Content**

| Element | Detail |
|---------|--------|
| Card | 500 px wide, padding 24 px, rounded, `backgroundColor`, text `textColor`; enters with opacity 0 to 1 and y -20 to 0 over 0.5 s (easeOutQuart curve 0.25, 0.46, 0.45, 0.94) |
| Title | `breakTitle`, 30 px semibold |
| End button | "Cancel Break" below 50 percent, "End Break" from 50 percent; only if `endBreakEnabled` |
| Message | `breakMessage`, 18 px medium, 80 percent opacity, newlines preserved |
| Remaining time | "MM : SS", tabular digits, 60 percent opacity, right-aligned |
| Progress bar | 8 px, track white at 20 percent, fill `textColor`, width = elapsed fraction, updated every 50 ms |
| Content fade-in | opacity 0 to 1 over 0.8 s after a 0.5 s delay |
| Backdrop | full display, colour = `backgroundColor` with each channel multiplied by 0.3, opacity animates 0 to `backdropOpacity` over 0.5 s |
| Exit | card fades and rises 20 px over 0.5 s; backdrop fades over 0.5 s after a 0.3 s delay; window closes after 500 ms |

**TABLE 6.6 — Break Phase Window Geometry (`BREAK_WINDOW_RESIZE`)**

| `showBackdrop` | Window |
|---------------|--------|
| true | Full bounds of the display nearest the window |
| false | 500 x 300, centred on that display; the rest of the screen stays usable |

Break windows are never focusable and are shown with `showInactive()`. Typing continues to go to the application the user was in; the backdrop blocks the mouse, not the keyboard. They float over full-screen applications and on every virtual desktop.

### 6.7 Notification Mode

No windows. A native notification titled "Time for a break!" with the plain-text message, the start sound (unless None), and an immediately rescheduled next break. On Windows and Linux the notification closes after 5 s. The Length, Backdrop and Immediately-start controls are disabled in this mode because they do not apply; Snooze and Skip remain editable but have no effect.

### 6.8 Tray Menu

Drawn in `diagram-tray-menu.mmd`.

**TABLE 6.7 — Tray Menu Items**

| Item | Visible when | Action |
|------|-------------|--------|
| "Next break in N minutes" / "in 1 minute" / "in less than a minute" (disabled label) | `breakTime` set, in working hours, enabled, not having a break | — |
| "Disabled for 1h 20m" / "Disabled for 45m" / "Disabled for <1m" (disabled label) | `disableEndTime` set and breaks disabled | — |
| "Outside of working hours" (disabled label) | not in working hours | — |
| "Idle" (disabled label) | `checkIdle()` true | — |
| separator | | |
| "Enable" | breaks disabled | enable, clear `disableEndTime` |
| "Disable..." submenu: "Indefinitely", "30 minutes", "1 hour", "2 hours", "4 hours", "Rest of day" | breaks enabled | Chapter 3.6 |
| "Start break now" | not having a break | `startBreakNow()` |
| separator | | |
| "Settings..." | always | open Settings |
| "About..." | always | dialog: "BreakTimer", "Build: 2.1.0", website https://breaktimer.app, source URL, licence line |
| "Quit" | always | exit |

N in "Next break in N minutes" is the whole-minute difference (truncated). The macOS title, when enabled, is a leading space plus a compact duration: "<1m" under 60 s, "25m", "1h", "1h5m". It is empty when text is off, breaks are off, outside working hours or during a break; "time since last break" mode uses Table 4.4's clock.

### 6.9 Audio

Ten WAV files in `public/sounds`: `{gong,blip,bloop,ping,scifi}_{start,end}.wav`. The hidden Sounds window plays them with Howler at the requested volume (0 to 1), creating a new `Howl` per play so that overlapping sounds are possible. **TABLE 6.8** lists when each plays.

**TABLE 6.8 — Sound Events**

| Event | File |
|-------|------|
| Notification-mode break | `<type>_start.wav` |
| Popup break phase begins (primary window, once) | `<type>_start.wav` |
| Popup break ends, naturally or by button (primary window) | `<type>_end.wav` |
| Preview button in Settings | `<type>_start.wav` |
| Snooze, Skip, strip appearance, idle reset | none |
