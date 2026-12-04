// PRD Chapter 9 D01 to D05, D07 on the v2-final tabs: every control of
// Study Table 6.2 is reachable, its "disabled when" rule holds, and each
// change reaches the engine at once (instant apply).
import 'package:blink/domain/settings.dart';
import 'package:blink/presentation/look/look_screen.dart';
import 'package:blink/presentation/schedule/schedule_screen.dart';
import 'package:blink/presentation/settings/settings_screen.dart';
import 'package:blink/presentation/widgets/blink.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_bridge.dart';

Finder toggle(String label) =>
    find.byWidgetPredicate((w) => w is BlinkToggle && w.semanticLabel == label);

bool toggleOn(WidgetTester tester, String label) =>
    tester.widget<BlinkToggle>(toggle(label)).onChanged != null;

BlinkValueCard valueCard(WidgetTester tester, String label) =>
    tester.widget<BlinkValueCard>(
      find.byWidgetPredicate((w) => w is BlinkValueCard && w.label == label),
    );

Future<FakeBridge> show(
  WidgetTester tester,
  Widget page, [
  Settings saved = Settings.defaults,
]) async {
  final bridge = FakeBridge(saved: saved);
  await pumpWith(tester, bridge, child: page);
  return bridge;
}

void main() {
  group('Schedule', () {
    testWidgets('D01 type, interval, length and working hours', (tester) async {
      await show(tester, const ScheduleScreen());
      for (final t in [
        'Popup break',
        'Notification',
        'Break every',
        'Break lasts',
        'Working hours',
        'Only show breaks during your work schedule',
      ]) {
        expect(find.text(t), findsWidgets, reason: t);
      }
      expect(valueCard(tester, 'Break every').value, '28');
      expect(valueCard(tester, 'Break lasts').value, '2');
    });

    testWidgets('instant apply: + on the interval saves at once', (
      tester,
    ) async {
      final bridge = await show(tester, const ScheduleScreen());
      await tester.tap(find.bySemanticsLabel('Increase Break every'));
      await tester.pumpAndSettle();
      expect(bridge.saved.breakFrequencySeconds, 29 * 60);
      expect(bridge.calls, ['save']);
    });

    testWidgets('D02 breaks off disables type, times and working hours', (
      tester,
    ) async {
      await show(
        tester,
        const ScheduleScreen(),
        Settings.defaults.copyWith(breaksEnabled: false),
      );
      expect(valueCard(tester, 'Break every').enabled, isFalse);
      expect(valueCard(tester, 'Break lasts').enabled, isFalse);
      expect(toggleOn(tester, 'Working hours'), isFalse);
      expect(
        tester
            .widget<BlinkSegmented<NotificationType>>(
              find.byType(BlinkSegmented<NotificationType>),
            )
            .onChanged,
        isNull,
      );
    });

    testWidgets('D02 notification type disables the length', (tester) async {
      final bridge = await show(tester, const ScheduleScreen());
      await tester.tap(find.text('Notification'));
      await tester.pumpAndSettle();
      expect(bridge.saved.notificationType, NotificationType.notification);
      expect(valueCard(tester, 'Break lasts').enabled, isFalse);
    });

    testWidgets('D07 a day: enable, add and remove ranges, copy', (
      tester,
    ) async {
      final bridge = await show(
        tester,
        const ScheduleScreen(),
        Settings.defaults.copyWith(workingHoursEnabled: true),
      );
      await tester.tap(find.bySemanticsLabel(RegExp('^Sunday')));
      await tester.pumpAndSettle();
      expect(find.text('Breaks on Sunday'), findsOneWidget);
      await tester.tap(toggle('Breaks on Sunday'));
      await tester.pumpAndSettle();
      expect(bridge.saved.hoursFor(Weekday.sunday).enabled, isTrue);
      expect(bridge.saved.hoursFor(Weekday.sunday).ranges, [
        defaultWorkingRange,
      ]);
      // One range: no remove button (the last range stays).
      expect(find.bySemanticsLabel('Remove range'), findsNothing);
      await tester.tap(find.text('Add range'));
      await tester.pumpAndSettle();
      expect(bridge.saved.hoursFor(Weekday.sunday).ranges, hasLength(2));
      await tester.tap(find.bySemanticsLabel('Remove range').first);
      await tester.pumpAndSettle();
      expect(bridge.saved.hoursFor(Weekday.sunday).ranges, hasLength(1));

      await tester.tap(find.text('Copy to other days'));
      await tester.pumpAndSettle();
      final apply = find.widgetWithText(BlinkSolidButton, 'Apply');
      expect(tester.widget<BlinkSolidButton>(apply).onPressed, isNull);
      await tester.tap(find.bySemanticsLabel('Saturday').last);
      await tester.pump();
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(bridge.saved.hoursFor(Weekday.saturday).enabled, isTrue);
    });

    testWidgets('D07 a From time from the wheel follows the desktop rule', (
      tester,
    ) async {
      final bridge = await show(
        tester,
        const ScheduleScreen(),
        Settings.defaults.copyWith(workingHoursEnabled: true),
      );
      await tester.tap(find.bySemanticsLabel(RegExp('^Monday')));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('From 09:00'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListWheelScrollView), const Offset(0, -83));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        bridge.saved.hoursFor(Weekday.monday).ranges.first.fromMinutes,
        greaterThan(9 * 60),
      );
    });
  });

  group('Look', () {
    testWidgets('D01 colours, backdrop, words and sound', (tester) async {
      await show(tester, const LookScreen());
      for (final t in [
        'Colours',
        'Backdrop',
        'Title',
        'Message',
        'Sound',
        'In silent and Do Not Disturb',
        'Pause media during breaks',
        'Gong',
        'Sci-fi',
      ]) {
        await reveal(tester, find.text(t).first);
        expect(find.text(t), findsWidgets, reason: t);
      }
    });

    testWidgets('a colour set saves both colours', (tester) async {
      final bridge = await show(tester, const LookScreen());
      await tester.tap(find.bySemanticsLabel('Teal'));
      await tester.pumpAndSettle();
      expect(bridge.saved.backgroundColor, '#16a085');
      expect(bridge.saved.textColor, '#ffffff');
    });

    testWidgets('D05 Reset restores the default colours and opacity', (
      tester,
    ) async {
      final bridge = await show(
        tester,
        const LookScreen(),
        Settings.defaults.copyWith(
          backgroundColor: '#123456',
          textColor: '#abcdef',
          backdropOpacity: .4,
        ),
      );
      await tester.tap(find.bySemanticsLabel('Custom colours'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(bridge.saved.backgroundColor, Settings.defaults.backgroundColor);
      expect(bridge.saved.textColor, Settings.defaults.textColor);
      expect(bridge.saved.backdropOpacity, Settings.defaults.backdropOpacity);
    });

    testWidgets('D02 notifications disable the backdrop', (tester) async {
      await show(
        tester,
        const LookScreen(),
        Settings.defaults.copyWith(
          notificationType: NotificationType.notification,
        ),
      );
      expect(toggleOn(tester, 'Backdrop'), isFalse);
    });

    testWidgets('a sound scene saves and previews at the volume', (
      tester,
    ) async {
      final bridge = await show(tester, const LookScreen());
      await reveal(tester, find.bySemanticsLabel('Ping'));
      await tester.tap(find.bySemanticsLabel('Ping'));
      await tester.pumpAndSettle();
      expect(bridge.saved.soundType, SoundType.ping);
      expect(bridge.calls, contains('preview PING 1.0'));
    });
  });

  testWidgets('Pause media during breaks is off, and turns on', (tester) async {
    final bridge = await show(tester, const LookScreen());
    await reveal(tester, toggle('Pause media during breaks'));
    expect(find.text('Off · media keeps playing'), findsOneWidget);
    await tester.tap(toggle('Pause media during breaks'));
    await tester.pumpAndSettle();
    expect(bridge.saved.pauseMediaDuringBreaks, isTrue);
  });

  group('Settings', () {
    testWidgets('theme: Light, Device or Dark applies at once', (tester) async {
      final bridge = await show(tester, const SettingsScreen());
      await reveal(tester, find.text('Dark'));
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(bridge.saved.appTheme, AppTheme.dark);
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(bridge.saved.appTheme, AppTheme.light);
    });

    testWidgets('D01 behaviour, highlight and phone rows', (tester) async {
      await show(tester, const SettingsScreen());
      for (final t in [
        'Snooze',
        'Skip',
        'Immediately start breaks',
        'Allow ending break early',
        'Smart breaks',
        'Highlight',
        'Start at boot',
        'Status text',
        'Permissions',
        'About Blink',
        'Quit',
      ]) {
        await reveal(tester, find.text(t).first);
        expect(find.text(t), findsWidgets, reason: t);
      }
    });

    testWidgets('D03 immediate start disables Snooze and Skip', (tester) async {
      final bridge = await show(tester, const SettingsScreen());
      expect(toggleOn(tester, 'Snooze'), isTrue);
      await tester.tap(toggle('Immediately start breaks'));
      await tester.pumpAndSettle();
      expect(bridge.saved.immediatelyStartBreaks, isTrue);
      expect(toggleOn(tester, 'Snooze'), isFalse);
      expect(toggleOn(tester, 'Skip'), isFalse);
    });

    testWidgets('D02 notifications disable immediate start', (tester) async {
      await show(
        tester,
        const SettingsScreen(),
        Settings.defaults.copyWith(
          notificationType: NotificationType.notification,
        ),
      );
      expect(toggleOn(tester, 'Immediately start breaks'), isFalse);
    });

    testWidgets('a highlight applies at once', (tester) async {
      final bridge = await show(tester, const SettingsScreen());
      await tester.tap(find.bySemanticsLabel('Lime'));
      await tester.pumpAndSettle();
      expect(bridge.saved.highlightColor, HighlightColor.lime);
    });

    testWidgets('D01 D02 Snooze page: length and limit follow the switch', (
      tester,
    ) async {
      final bridge = await show(tester, const SettingsScreen());
      await tester.tap(find.text('Snooze'));
      await tester.pumpAndSettle();
      expect(valueCard(tester, 'Snooze for').enabled, isTrue);
      for (final o in ['1', '2', '3', '4', '5', 'No limit']) {
        expect(find.text(o), findsOneWidget, reason: o);
      }
      await tester.tap(find.text('3'));
      await tester.pumpAndSettle();
      expect(bridge.saved.postponeLimit, 3);
      await tester.tap(toggle('Snooze'));
      await tester.pumpAndSettle();
      expect(valueCard(tester, 'Snooze for').enabled, isFalse);
    });

    testWidgets('D02 Smart breaks page follows its switch', (tester) async {
      await show(tester, const SettingsScreen());
      await tester.tap(find.text('Smart breaks'));
      await tester.pumpAndSettle();
      expect(valueCard(tester, 'Minimum idle time').enabled, isTrue);
      expect(
        toggleOn(tester, 'Show notification when break automatically detected'),
        isTrue,
      );
      await tester.tap(toggle('Smart breaks'));
      await tester.pumpAndSettle();
      expect(valueCard(tester, 'Minimum idle time').enabled, isFalse);
    });

    testWidgets('D02 status text off disables its mode', (tester) async {
      await show(
        tester,
        const SettingsScreen(),
        Settings.defaults.copyWith(trayTextEnabled: false),
      );
      await reveal(tester, find.text('Status text'));
      await tester.tap(find.text('Status text'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<BlinkSegmented<TrayTextMode>>(
              find.byType(BlinkSegmented<TrayTextMode>),
            )
            .onChanged,
        isNull,
      );
    });

    testWidgets('Permissions page: state, fix and the manufacturer note', (
      tester,
    ) async {
      final bridge = FakeBridge(
        perms: (
          notificationsRequired: true,
          notifications: true,
          overlay: false,
          batteryExempt: true,
        ),
      );
      await pumpWith(tester, bridge, child: const SettingsScreen());
      await reveal(tester, find.text('1 needed'));
      await tester.tap(find.text('Permissions'));
      await tester.pumpAndSettle();
      expect(find.text('Allowed'), findsNWidgets(2));
      await tester.tap(
        find.byWidgetPredicate(
          (w) =>
              w is BlinkCircleButton && w.label == 'Fix Appear over other apps',
        ),
      );
      expect(bridge.calls, ['openOverlaySettings']);
      expect(find.textContaining('Autostart'), findsOneWidget);
    });

    testWidgets('FR-BG-18 Quit asks first', (tester) async {
      final bridge = await show(tester, const SettingsScreen());
      await reveal(tester, find.text('Quit'));
      await tester.tap(find.text('Quit'));
      await tester.pumpAndSettle();
      expect(find.text('Quit Blink?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(bridge.calls, isEmpty);
    });
  });
}
