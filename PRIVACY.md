# Blink privacy policy

Effective 3 December 2026.

Blink does not collect, transmit or sell any personal or device data.
The app has no internet permission, no accounts, no analytics, no
advertising and no crash reporting service.

## What stays on your device

- **Settings** you choose (break times, working hours, messages, colours,
  sounds) are stored in the app's private storage.
- **Runtime state** (when the next break is due) is stored the same way so
  breaks survive a restart.
- **Logs** of break events (for example "Break started") are kept in the
  app's private storage, at most 5 files of 1 MB, oldest deleted first.
  They contain no personal data.

Uninstalling Blink, or clearing its storage, deletes all of the above.

## When data leaves the app

Only when you ask it to:

- **Export settings** writes your settings to a file you choose.
- **Share logs** opens the Android share sheet with the log files; you
  pick the app that receives them.

## Permissions

- **Notifications**: break reminders and the status notification.
- **Display over other apps**: shows the break reminder above the app you
  are using.
- **Foreground service**: keeps the break schedule running.
- **Run at startup**: restarts the schedule after the phone reboots.

Android's WorkManager library, which runs Blink's restart check, adds
two more: **keep awake** and **view network connections**. Blink uses
neither for anything else and has no internet permission.

Blink reads whether the screen is on or locked and whether a call is in
progress, only to pause or postpone breaks. None of this is stored or
sent anywhere.

## Contact

Questions: open an issue at https://github.com/deveshmishra09/blink/issues.
