# v5 redesign plan (draft, not yet approved)

Reference: VaultscapesApp Profile tab (real app, studied on emulator 2026-12-04).
Its look: white page; "double-bezel" cards (outer ring #FAFAFA + 1px #E8E8E8,
5 px gap, inner #FFF + 1px #EFEFEF, radius 30/25); small uppercase tracked
section labels (11 px, .22em, #9A9A9A); 40 px rounded-square icon wells with
a hairline; one-line row titles (15 px w500) with short grey sub-lines; square
toggles; separate round nav pills, the active one with its label.
Landscape there: one full-width column (no two columns).

Mockup to build: docs/ui-overhaul/v5/v5-redesign.html (320x693 portrait,
693x320 landscape, light + dark), icons in icons.svg (copied from v2-final).

Screens
- Home: header (pause, Blink, sound) / title / arc hero card / Start pill /
  Breaks + Working hours cards only (Smart breaks and Sound cards removed).
- Schedule: no top-right toggle. BREAKS card (type, every, lasts).
  WORKING HOURS card: toggle row, then one row per day with a mini bar,
  times and a chevron (clearly editable). Day page: ranges as rows, Add range,
  Copy to other days.
- Look: preview; COLOURS (swatches + custom opens Bloom colour picker sheet,
  portal_labs bloom_color_picker); backdrop toggle + opacity; WORDS (title
  one-line field that scrolls correctly, message); SOUND list with play,
  volume, silent mode, pause media. Keyboard frame: nav bar hidden while
  typing, field scrolled into view.
- Settings: BREAKS / APPEARANCE (highlight dots, theme sun/phone/moon) /
  PHONE / About + Quit. All sub-lines one line.
- Nav: pills in a bar flush at the bottom (hairline top), close to the edge.
  Landscape: vertical pill column on the RIGHT, centred, ~8 px from edge.
- Landscape: single full-width column everywhere; Home hero goes horizontal
  (arc left, interval + Start right). Break page and strip keep current
  landscape layouts.

Sounds (to implement after approval)
- Remove bloop/ping/scifi (deleted by user); add the 9 new mp3s in
  assets/sounds; Blip becomes default; old BLOOP/PING/SCIFI values read as BLIP.
- Bad quality cause: SoundPlayer.kt uses SoundPool; blip_end/gong_end are
  39289 Hz, blip_start is Float32 WAV, and SoundPool truncates sounds over
  ~1 MB decoded (the 8.6 s mp3). Plan: play with MediaPlayer (or re-encode
  assets to 48 kHz Int16) and check on device.
- New sound names still to choose (filenames are vendor names).

Other bugs to fix with the redesign
- Keyboard lifts the nav bar over the Look fields.
- Title field slides right while typing.
- Two-line wraps with a short second line: shorten copy to one line.
- assets/mascot.mp4 was added: ask what it is for.
