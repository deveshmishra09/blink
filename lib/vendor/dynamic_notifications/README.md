# Vendored: dynamic_notifications

Source: `skimboard/carryover-flutter/packages/dynamic_notifications` 0.1.0, a
Flutter port of expo-dynamic-notifications
(https://github.com/expo/expo-dynamic-notifications), MIT licence, Copyright
(c) 2015-present 650 Industries, Inc. (aka Expo). The licence text is in
`LICENSE` next to this file.

In-app notifications pulled out of the top-centre edge like liquid (drop,
expand, reveal), auto-dismissed, swipe up or tap to close, one at a time
(a new one queues). Blink uses it for its toasts.

`geometry.dart` is copied unchanged. Changes in `dynamic_notifications.dart`:

- the demo is left out
- `DynamicNotification.height`: one notification may be taller than the
  host's card
- `DynamicNotification.dismissible`: false ignores taps and swipes on the
  card (the break reminder closes only through its buttons)
- `DynamicNotifications.maybeOf`: the controller from a callback, without a
  dependency
- with animations disabled (Reduce Motion) the card appears and leaves at
  once
- the content is a screen-reader live region, so each one is announced
