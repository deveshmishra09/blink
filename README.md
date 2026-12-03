# Blink

Blink enforces periodic rest breaks on Android. It is a Flutter port of
[BreakTimer](https://github.com/tom-james-watson/breaktimer-app) 2.1.0, the
desktop break reminder, with the same scheduling rules: break frequency and
length, working hours, natural-break detection, snooze limits, skip, popup
breaks with a backdrop, or simple notifications.

## Licence

Blink is a derivative work of BreakTimer and is licensed under the GNU General
Public License, version 3 or later. See `LICENSE` and `NOTICE`.

## Documentation

The architecture study of BreakTimer and the migration PRD are in
`docs/breaktimer-port/` (start with `report/00-index.md` and
`prd/00-index.md`).

## Development

Work for the first release happens on `feat/breaktimer-android-v1`. Tasks are
tracked in GitHub Project https://github.com/users/mantavyam/projects/15;
update a task's status with:

```bash
scripts/project-status.sh <task-id> <todo|in-progress|done> [note]
```

Quality gate for every change:

```bash
dart format --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
```

## Source layout

- `lib/domain/`: pure Dart break engine (no Flutter, no I/O).
- `lib/application/`: engine driver, persistence, logging.
- `lib/platform/`: typed channels to the Android host.
- `lib/presentation/`: Settings, onboarding, Home, break overlay.
- `android/app/src/main/kotlin/com/devzshx/blink/`: foreground service,
  receivers, overlay host, notifications, sound.
