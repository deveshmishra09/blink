# Chapter 6
## USER INTERFACE SPECIFICATION

Desktop reference: Study Chapter 6. All strings are verbatim from the desktop unless the row says otherwise; "BreakTimer" becomes "Blink".

### 6.1 Surfaces

**TABLE 6.1 — Android Surfaces**

| Surface | Replaces | Entry |
|---------|----------|-------|
| Onboarding | Welcome modal | First launch while `appInitialized` is false |
| Home screen | Tray menu (full) | Launcher icon; status notification tap |
| Settings (4 tabs) | Settings window | Home screen "Settings"; tile long-press |
| Break overlay: strip, break card, backdrop | Break windows | Engine effects |
| `BreakActivity` | (fallback only, FR-ENG-17) | Fallback notification "Start" |
| Status notification | Tray icon, macOS title, tray status lines | Always while the service runs |
| Quick Settings tile | Tray Enable and Disable | User adds tile |
| App shortcuts | Tray Start break now and Disable items | Launcher long-press |
| Notifications: break, natural break, service stopped | Electron notifications | Engine effects |
| About | About dialog | Home screen menu |

### 6.2 Onboarding

**FR-UI-1** (must) Screen 1 shows the title "Blink runs in the background" and the text "The app can be accessed via your notification shade, Quick Settings tile and app shortcuts." with a primary button "Understood, let's go!". The screen cannot be dismissed with Back. Wording deviates from the desktop ("system tray") because Android has no tray.

**FR-UI-2** (must) The permission steps follow `diagram-android-permission-flow.mmd`: notifications (API 33 and later), overlay (when the type is Popup), battery guidance. Each step explains why in one sentence before opening a system screen, can be skipped, and is re-checked on every resume. `appInitialized` is set when the user finishes or skips the last step (desktop: on "Understood").

**FR-UI-3** (must) On first run the engine sets `autoLaunch = true` (desktop index.ts step 4).

**FR-UI-4** (must) Missing permissions show a non-modal banner at the top of Settings with a "Fix" button: "Popup breaks need permission to appear over other apps." and "Notifications are off, so the status line and notification breaks are hidden."

### 6.3 Settings

**FR-UI-5** (must) Header "Settings" with a **Save** action visible only when the draft differs (deep equality) from the saved settings; Save sends `setSettings` and shows a snackbar "Settings saved". Leaving the screen with unsaved changes discards them (E21), matching desktop.

**FR-UI-6** (must) Four tabs, same order and names: General, Working Hours, Customization, System. Tabs are scrollable top tabs on phones and a fixed tab bar on tablets. Every card, control, label, helper text, option list and disabled rule of Study Table 6.2 is reproduced, with these Android changes:

**TABLE 6.2 — Settings Deviations**

| Card | Desktop | Android |
|------|---------|---------|
| Smart Breaks helper | "Automatically detect natural breaks and reset the break timer." | "Automatically detect natural breaks (screen off or locked) and reset the break timer." (FR-BG-11) |
| Start at login | title "Start at login", helper "...when you log into your computer." | title "Start at boot", helper "Automatically start Blink when your device starts." |
| Menu Bar Text (macOS only) | title "Menu Bar Text", helper "Show timing information next to the menu bar icon." | Shown on all devices: title "Status Text", helper "Show timing information in the status notification and Quick Settings tile." Same select options |
| System tab extras | — | "Permissions" card (notification, overlay, battery states with Fix buttons) and "Background" card (OEM guidance, FR-BG-20) |
| Theme colour inputs | native colour input | Colour picker sheet with hex field (`#rrggbb`) and a swatch grid; the card previews the colours as on desktop |
| Time inputs | segmented keyboard input | `TimeInput` widget: three numeric segments with the same clamping (hours 0 to 23, minutes and seconds 0 to 59, total 0 to 86399), numeric keyboard, auto-advance after two digits, and up and down steppers that wrap like the arrow keys |

**FR-UI-7** (must) Working Hours tab: per-day switch and ranges; "+" on the first range adds 09:00 to 18:00; "copy" opens a sheet "Copy ranges to:" with seven checkboxes (current day checked and disabled) and "Apply" (disabled until one is chosen), copying `enabled` and ranges; "X" on other ranges removes them; the last range cannot be removed. Validation: a start at or after the end moves the end to `min(start + 30, 23:59)` (fix E27); an end at or before the start is ignored (E28).

**FR-UI-8** (must) Sound select lists None, Gong, Blip, Bloop, Ping, Sci-fi with a play button (hidden for None) that previews the start sound at the draft volume through the service. Volume slider 0 to 100 percent with step 1 percent; backdrop opacity slider 20 to 100 percent with step 5 percent; labels as desktop.

**FR-UI-9** (must) Settings follow the system light or dark theme; Inter is the font.

### 6.4 Break Overlay

**FR-OVL-1** (must) One overlay engine renders three states from a `BreakSession`: strip, break card, closing. Content, colours, text sizes and animations follow Study Tables 6.4 and 6.5, scaled from px to dp one to one.

**FR-OVL-2** (must) Strip window: `TYPE_APPLICATION_OVERLAY`, flags `FLAG_NOT_FOCUSABLE | FLAG_NOT_TOUCH_MODAL | FLAG_LAYOUT_IN_SCREEN`, gravity top-centre, y = 16 dp below the status bar inset, width = `min(screen width - 32 dp, 450 / 500 / 570 dp by visible buttons)` (fix D2), height wraps content (80 dp minimum). On narrow screens (under 400 dp) the buttons wrap under the text.

**FR-OVL-3** (must) Strip content: "Start your break when ready..." for 60 s, then "Break starting in Ns..." with the 15 percent fill; subtitle from `sinceLastBreak`; buttons Start, Snooze, Skip by the rules of FR-ENG-12. Entry animation: opacity and scale 0.9 to 1 and 10 dp slide, 300 ms.

**FR-OVL-4** (must) Break phase with backdrop: window `MATCH_PARENT` both ways, `FLAG_NOT_FOCUSABLE | FLAG_LAYOUT_IN_SCREEN | FLAG_LAYOUT_NO_LIMITS`, consumes all touches outside the card, drawn edge to edge behind system bars; backdrop colour = each channel of `backgroundColor` times 0.3, opacity animates from 0 to `backdropOpacity` over 500 ms.

**FR-OVL-5** (must) Break phase without backdrop: centred window wrapping a card of `min(500 dp, screen width - 32 dp)`, `FLAG_NOT_TOUCH_MODAL`, so the rest of the screen remains usable (desktop 500 x 300 window).

**FR-OVL-6** (must) Break card: title (30 sp semibold), "Cancel Break" or "End Break" outline button when `endBreakEnabled`, message (18 sp, 80 percent opacity, newlines kept), remaining "MM:SS" (tabular figures, fix D1), 8 dp progress bar updated at 50 ms (or per frame), card entrance 500 ms with curve `Cubic(0.25, 0.46, 0.45, 0.94)`, content fade-in 800 ms after a 500 ms delay.

**FR-OVL-7** (must) Closing: card fades and rises 20 dp over 500 ms, backdrop fades over 500 ms after 300 ms; the window is removed after 500 ms. Snooze and Skip close the same way.

**FR-OVL-8** (must) Hardware Back and Home are not intercepted (the overlay is not focusable): the user can leave to the launcher, where the overlay remains, as desktop break windows stay on top of every app and workspace.

**FR-OVL-9** (must) Overlays are not drawn over the keyguard (platform rule, consistent with FR-ENG-14). On Android 12 and later the system hides overlays on some system screens (for example permission dialogs); this is accepted.

**FR-OVL-10** (may) External displays: when `DisplayManager` reports extra displays, show a mirrored overlay on each with the same session; primary is the default display (desktop `windowId` 0).

**FR-OVL-11** (must) Accessibility: overlay buttons have content labels; the remaining time is announced every minute when TalkBack is on; text respects the system font scale up to 1.3 before wrapping.

### 6.5 Notifications

**TABLE 6.3 — Notification Channels**

| Channel id | Name shown to user | Importance | Sound | Use |
|-----------|--------------------|-----------|-------|-----|
| `status` | Status | Low | none | Ongoing FGS notification |
| `breaks` | Breaks | High | none (app plays its own) | Notification-mode break; popup fallback (FR-ENG-17) |
| `natural_breaks` | Detected breaks | Default | none | "Break automatically detected" |
| `service` | Service | Default | default | "Blink stopped. Tap to resume breaks." |

**FR-NOT-1** (must) Notification-mode break: title "Time for a break!", body `stripHtml(breakMessage)`, `setTimeoutAfter(5000)` (desktop auto-close), tap opens Home.

**FR-NOT-2** (must) Natural-break notice: title "Break automatically detected", body "Away for HH:MM:SS", timeout 5000 ms, only when `idleResetEnabled && idleResetNotification`.

**FR-NOT-3** (must) Status notification: title from the tray rules (Study Table 6.7 status lines, in priority order: "Next break in N minutes", "Disabled for X", "Outside of working hours", "Breaks disabled", "Break in progress"); when status text is enabled, the compact time (`trayTextMode`) is the subtitle. Actions (at most three): "Start break now" (hidden during a break), "Disable 1 hour" or "Enable", "Settings". Tap opens Home.

### 6.6 Home Screen (Full Tray Menu)

**FR-UI-10** (must) Home shows: the status line(s) of Study Table 6.7 with the same visibility rules; a large "Start break now" button (hidden during a break); "Enable" when disabled; "Disable..." opening a sheet with "Indefinitely", "30 minutes", "1 hour", "2 hours", "4 hours", "Rest of day"; and a menu with "Settings", "About", "Quit" (FR-BG-18). This is the only surface with every tray item; the others are shortcuts.

### 6.7 Quick Settings Tile and Shortcuts

**FR-UI-11** (must) Tile "Breaks": active when enabled, inactive when disabled; subtitle = compact status (for example "25m" or "Disabled for 45m"); tap toggles Enable or Disable indefinitely; long-press opens Settings (`ACTION_QS_TILE_PREFERENCES`).

**FR-UI-12** (must) Static app shortcuts: "Start break now", "Disable for 1 hour", "Disable for rest of day", "Enable breaks". They send the protected intents of Chapter 2, row 30.

### 6.8 About

**FR-UI-13** (must) About shows "Blink", "Build: <version>", the project website and source links, the licence line, the BreakTimer attribution ("Based on BreakTimer by Tom Watson, GPL-3.0-or-later"), "Share logs" and "Import or export settings" (FR-SET-9).

### 6.9 Sounds

**FR-SND-1** (must) The ten WAV files are bundled under `assets/sounds/` with the desktop names and preloaded into `SoundPool` when the service starts. Playback events follow Study Table 6.8 exactly, plus FR-ENG-11a. Volume is `breakSoundVolume` applied as the stream volume of the played sound (relative to the device's system or notification volume, not overriding it). Desktop has no silent mode; on Android the behaviour is set by FR-SND-2.

**FR-SND-2** (must, user decision 2026-12-03) A switch "Play sounds in silent and Do Not Disturb modes" in the Audio card, bound to `playSoundsWhenSilenced`, default **off**.
- Off: if the ringer mode is silent or vibrate, or `NotificationManager.getCurrentInterruptionFilter()` is not `INTERRUPTION_FILTER_ALL`, the sound is skipped and the skip is logged with the reason.
- On: the sound plays with `AudioAttributes.USAGE_ALARM`, which sounds in silent and vibrate modes and in Do Not Disturb modes that allow alarms. In "Total silence" (`INTERRUPTION_FILTER_NONE`) Android mutes alarms too and no app can override it without changing the user's DND state; the sound is then skipped and logged, and the switch's helper text says so: "Total silence still mutes sounds."
- Never during a call (FR-ENG-25).
- The Settings preview button follows the same rule, so the user hears what a break will do.
