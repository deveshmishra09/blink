# Vendored from portal_labs

Source: https://pub.dev/packages/portal_labs version 0.38.0
(https://github.com/lportals/portal_labs), MIT licence, Copyright (c) 2026
Luis Portal. The licence text is in `LICENSE` next to this file.

Only `discrete_tabs` is used (the tab bar and the landscape rail). Changes
made for Blink:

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
