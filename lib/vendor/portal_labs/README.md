# Vendored from portal_labs

Source: https://pub.dev/packages/portal_labs version 0.38.0
(https://github.com/lportals/portal_labs), MIT licence, Copyright (c) 2026
Luis Portal. The licence text is in `LICENSE` next to this file.

Four components are used. `disclosure_switch` comes from 0.37.0 (the
file is the same in 0.38.0). (`stacked_toast_interaction` was used for the
toasts until Blink moved them to `../../dynamic_notifications`.)

`discrete_tabs` (the tab bar and the landscape rail). Changes made for Blink:

- imports `package:material_ui` instead of `package:flutter/material.dart`
- `fill` mode: the tabs share the full width of the bar; the selected pill
  grows (with the original 600 ms easeOutBack bounce) and the others shrink
  to an icon
- `axis`: a vertical, icon-only rail for landscape (no label to expand)
- size, icon size, padding and label style in `DiscreteTabsStyle`; shadows
  optional (none inside Blink's floating bar)
- selection haptic moved to `HapticFeedback.selectionClick`; re-tapping the
  selected tab is reported (Blink scrolls that tab to the top)
- screen-reader semantics: each tab is a selected/unselected button with
  its label
- the shimmer runs once per selection and is skipped when animations are
  disabled

`bloom_color_picker` (Look > Custom colours), copied unchanged except:

- imports `package:material_ui` instead of `package:flutter/material.dart`,
  with the imports sorted
- one `final` made `const` for the analyzer
- `didUpdateWidget` adopts a new `initialColor` while the picker is closed
  (so Look's Reset shows), letting the host key it by label only: keyed
  by its colour, the first lightness drag saved a new colour, re-keyed the
  picker and closed the bloom

`disclosure_switch` (Settings > Warn before breaks). Changes made for Blink:

- imports `package:material_ui`; no `PortalTheme`: the header colour, text
  styles, radius, inset and paddings are parameters, and the switch is the
  host's own (`toggle`), so it matches every other switch in the app
- an optional subtitle, cross-faded when it changes
- `onChanged` may be null (disabled); tapping the header toggles too
- the header reports `expanded` to screen readers
- the open/close springs are kept (stiffness 250 / damping 12 open, 200 /
  28 close); the reveal fades and slides in by 15 % of its height; jumps
  without animation when animations are disabled
- squircle header; the outer container and its border are dropped (Blink
  puts the switch inside its own card)

`premium_progress_stepper` (the onboarding steps): only
`PremiumProgressIndicator` and its painter, in
`premium_progress_indicator.dart`, with the style model:

- imports `package:material_ui`; the actions and bounce buttons are left out
- with animations disabled the pill jumps to the step instead of springing
