# Play Console declarations

Answers for the Play Console forms, kept with the code so they change
when the app does. PRD Chapter 7 and risk R2.

## Foreground service (App content > Foreground service permissions)

Type: **Special use** (`FOREGROUND_SERVICE_SPECIAL_USE`).

Subtype (manifest `PROPERTY_SPECIAL_USE_FGS_SUBTYPE`): "Schedules and
shows user-configured rest breaks during the user's working hours".

Justification:

> Blink is a break reminder. The user sets how often they want a break
> (for example every 28 minutes) and during which working hours. A
> foreground service keeps a single schedule that must react within a
> second to screen-on, screen-off, unlock and call events: it pauses the
> countdown while the screen is off, counts a locked or idle screen as a
> natural break, postpones breaks during calls and shows the break overlay
> exactly when the break is due. None of the other types fit: it is not
> data sync, media, location, health or a phone call; WorkManager and
> exact alarms cannot observe screen and call state, and break reminders
> repeat too often for alarms. The ongoing notification shows the time to
> the next break and offers Start break now, Disable and Settings, so the
> user always sees and controls the service. Turning breaks off or tapping
> Quit stops the service.

Video (required): record the following on a phone running the release
build.

1. Open Blink, show the status notification with its countdown.
2. Wait for a break: the strip appears over another app; tap Start; the
   break card counts down and ends.
3. Lock the phone; unlock; show the notification reporting the break.
4. Tap Disable in the notification; show the service stopping its
   countdown, then Quit from the menu and show the notification gone.

## Display over other apps

No declaration form; the reviewer sees it in the video above. The app
asks for it on a dedicated onboarding page and works without it,
offering breaks by notification (FR-ENG-17).

## Data safety

- Does the app collect or share user data? **No.**
- Is data encrypted in transit? Not applicable: no network access.
- Can users request deletion? Not applicable: nothing is collected;
  uninstalling deletes local data.

Log sharing is user-initiated through the Android share sheet, which
Play's definition does not count as collection.

## Other forms

| Form | Answer |
|---|---|
| Privacy policy | Link to `PRIVACY.md` on the default branch |
| Ads | No ads |
| App access | All functionality available without an account |
| Content rating | IARC questionnaire: utility, no user content, no violence: expect Everyone / PEGI 3 |
| Target audience | 18 and over (avoids the Families policy; nothing is unsuitable for younger users) |
| News app | No |
| Health apps | Not a health or medical app; break reminders only |
| Government app | No |
| Financial features | None |
