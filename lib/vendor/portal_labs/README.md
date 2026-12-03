# Vendored from portal_labs

Source: https://pub.dev/packages/portal_labs version 0.38.0
(https://github.com/lportals/portal_labs), MIT licence, Copyright (c) 2026
Luis Portal. The licence text is in `LICENSE` next to this file.

Only `slot_picker_interaction` is used (Working Hours editor). Changes made
for Blink:

- imports `package:material_ui` instead of the deprecated
  `package:flutter/material.dart`; the iOS Cupertino time picker branch is
  removed (Android only)
- callback types declared, a `dynamic` list fixed, deprecated
  `SizeTransition.axisAlignment` replaced by `alignment`
- an enabled item is always expanded (no separate expanded set)
- `enabled` and `itemActionBuilder` parameters added
- the remove button is hidden on the last range (BreakTimer rule)
- colours come from `SlotPickerStyle` (no hard-coded white), and the time
  picker follows the app theme
- screen-reader labels for headers, time fields, add and remove buttons
