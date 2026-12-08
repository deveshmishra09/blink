// PRD Chapter 9 D01 to D05, D07 on the v2-final tabs: every control of
// Study Table 6.2 is reachable, its "disabled when" rule holds, and each
// change reaches the engine at once (instant apply).
import 'package:blink/domain/settings.dart';
import 'package:blink/presentation/look/look_screen.dart';
import 'package:blink/presentation/schedule/schedule_screen.dart';
import 'package:blink/presentation/settings/settings_screen.dart';
import 'package:blink/presentation/widgets/blink.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desktop_hours.dart';
import 'fake_bridge.dart';

Finder toggle(String label) =>
    find.byWidgetPredicate((w) => w is BlinkToggle && w.semanticLabel == label);

bool toggleOn(WidgetTester tester, String label) =>
    tester.widget<BlinkToggle>(toggle(label)).onChanged != null;

BlinkValueRow valueCard(WidgetTester tester, String label) =>
    tester.widget<BlinkValueRow>(
      find.byWidgetPredicate((w) => w is BlinkValueRow && w.label == label),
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

/// The warning strip on (Blink's default starts breaks at once).
final _warned = Settings.defaults.copyWith(immediatelyStartBreaks: false);

void main() {
  testWidgets('defaults: breaks begin at once, End breaks early on', (
    tester,
  ) async {
    expect(Settings.defaults.immediatelyStartBreaks, isTrue);
    expect(Settings.defaults.endBreakEnabled, isTrue);
    await show(tester, const SettingsScreen());
    expect(find.text('Breaks begin at once'), findsOneWidget);
    expect(toggle('Snooze'), findsNothing);
  });

  group('Schedule', () {
    testWidgets('D01 type, interval, length and working hours', (tester) async {
      await show(tester, const ScheduleScreen());
      for (final t in [
        'Popup',
        'Notification',
        'Break every',
        'Break lasts',
        'Work hours only',
        'Pause breaks outside',
      ]) {
        expect(find.text(t), findsWidgets, reason: t);
      }
      expect(valueCard(tester, 'Break every').value, '20');
      expect(valueCard(tester, 'Break every').unit, 'min');
      expect(valueCard(tester, 'Break lasts').value, '20');
      expect(valueCard(tester, 'Break lasts').unit, 'sec');
    });

    testWidgets('instant apply: + on the interval saves at once', (
      tester,
    ) async {
      final bridge = await show(tester, const ScheduleScreen());
      await tester.tap(find.bySemanticsLabel('Increase Break every'));
      await tester.pumpAndSettle();
      expect(bridge.saved.breakFrequencySeconds, 21 * 60);
      expect(bridge.calls, ['save']);
    });

    testWidgets('v5: breaks paused from Home leave the schedule editable', (
      tester,
    ) async {
      await show(
        tester,
        const ScheduleScreen(),
        Settings.defaults.copyWith(breaksEnabled: false),
      );
      expect(valueCard(tester, 'Break every').enabled, isTrue);
      expect(valueCard(tester, 'Break lasts').enabled, isTrue);
      expect(toggleOn(tester, 'Working hours'), isTrue);
      expect(
        tester
            .widget<BlinkSegmented<NotificationType>>(
              find.byType(BlinkSegmented<NotificationType>),
            )
            .onChanged,
        isNotNull,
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
      final bridge = await show(tester, const ScheduleScreen(), desktopHours);
      await tester.tap(find.bySemanticsLabel(RegExp('^Sunday')));
      await tester.pumpAndSettle();
      expect(find.text('Breaks on Sunday'), findsOneWidget);
      await tester.tap(toggle('Breaks on Sunday'));
      await tester.pumpAndSettle();
      expect(bridge.saved.hoursFor(Weekday.sunday).enabled, isTrue);
      expect(bridge.saved.hoursFor(Weekday.sunday).ranges, [_desktopRange]);
      // One range: no remove button (the last range stays).
      expect(find.bySemanticsLabel('Remove range'), findsNothing);
      // Add range drafts a range that does not overlap; nothing is saved
      // until Save in the tray.
      expect(find.text('Discard').hitTestable(), findsNothing);
      await tester.tap(find.text('Add range'));
      await tester.pumpAndSettle();
      expect(find.text('18:05'), findsOneWidget);
      expect(find.text('19:05'), findsOneWidget);
      expect(bridge.saved.hoursFor(Weekday.sunday).ranges, hasLength(1));
      await tester.tap(_traySave);
      await tester.pumpAndSettle();
      expect(bridge.saved.hoursFor(Weekday.sunday).ranges, [
        _desktopRange,
        const WorkingHoursRange(fromMinutes: 1085, toMinutes: 1145),
      ]);
      expect(find.text('Hours saved'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Remove range').first);
      await tester.pumpAndSettle();
      expect(find.text('Discard'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Remove range'), findsNWidgets(2));
      await tester.tap(find.bySemanticsLabel('Remove range').first);
      await tester.pumpAndSettle();
      await tester.tap(_traySave);
      await tester.pumpAndSettle();
      expect(bridge.saved.hoursFor(Weekday.sunday).ranges, hasLength(1));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Copy to days'));
      await tester.pumpAndSettle();
      final apply = find.widgetWithText(BlinkActionPill, 'Apply');
      expect(tester.widget<BlinkActionPill>(apply).onPressed, isNull);
      await tester.tap(find.bySemanticsLabel('Saturday').last);
      await tester.pump();
      await tester.tap(apply);
      await tester.pumpAndSettle();
      expect(bridge.saved.hoursFor(Weekday.saturday).enabled, isTrue);
    });

    testWidgets('D07 a From time from the wheel follows the desktop rule', (
      tester,
    ) async {
      final bridge = await show(tester, const ScheduleScreen(), desktopHours);
      await tester.tap(find.bySemanticsLabel(RegExp('^Monday')));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('From 09:00'));
      await tester.pumpAndSettle();
      // The hour wheel, then Save in the sheet, then Save in the tray.
      await tester.drag(
        find.byType(ListWheelScrollView).first,
        const Offset(0, -83),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Save'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        bridge.saved.hoursFor(Weekday.monday).ranges.first.fromMinutes,
        9 * 60,
      );
      await tester.tap(_traySave);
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
        'COLOURS',
        'Backdrop',
        'Mascot',
        'Title',
        'Message',
        'SOUND',
        'Play in silent mode',
        'Pause media',
        'Break sound',
        'Nudge',
        'Gong',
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

    testWidgets('a sound saves and previews at the volume', (tester) async {
      final bridge = await show(tester, const LookScreen());
      await reveal(tester, find.bySemanticsLabel('Sound Chime'));
      await tester.tap(find.bySemanticsLabel('Sound Chime'));
      await tester.pumpAndSettle();
      expect(bridge.saved.soundType, SoundType.chime);
      expect(bridge.calls, contains('preview CHIME 0.7'));
    });
  });

  testWidgets('Pause media during breaks is on, and turns off', (tester) async {
    final bridge = await show(tester, const LookScreen());
    await reveal(tester, toggle('Pause media during breaks'));
    expect(find.text('Music and video stop'), findsOneWidget);
    await tester.tap(toggle('Pause media during breaks'));
    await tester.pumpAndSettle();
    expect(bridge.saved.pauseMediaDuringBreaks, isFalse);
  });

  group('Settings', () {
    testWidgets('theme: Light, Device or Dark applies at once', (tester) async {
      final bridge = await show(tester, const SettingsScreen());
      await reveal(tester, find.bySemanticsLabel('Dark'));
      await tester.tap(find.bySemanticsLabel('Dark'));
      await tester.pumpAndSettle();
      expect(bridge.saved.appTheme, AppTheme.dark);
      await tester.tap(find.bySemanticsLabel('Light'));
      await tester.pumpAndSettle();
      expect(bridge.saved.appTheme, AppTheme.light);
    });

    testWidgets('D01 behaviour, highlight and phone rows', (tester) async {
      await show(tester, const SettingsScreen(), _warned);
      for (final t in [
        'Snooze',
        'Skip',
        'Warn before breaks',
        'End breaks early',
        'Screen time',
        'Highlight',
        'Start at boot',
        'Status text',
        'Permissions',
        'About Blink',
        'Close',
        'Stop Blink',
      ]) {
        await reveal(tester, find.text(t).first);
        expect(find.text(t), findsWidgets, reason: t);
      }
    });

    testWidgets('D03 no warning hides Snooze and Skip', (tester) async {
      final bridge = await show(tester, const SettingsScreen(), _warned);
      expect(toggleOn(tester, 'Snooze'), isTrue);
      expect(find.text('Snooze or skip it first'), findsOneWidget);
      await tester.tap(toggle('Warn before breaks'));
      await tester.pumpAndSettle();
      expect(bridge.saved.immediatelyStartBreaks, isTrue);
      expect(find.text('Breaks begin at once'), findsOneWidget);
      expect(toggle('Snooze'), findsNothing);
      expect(toggle('Skip'), findsNothing);
      await tester.tap(toggle('Warn before breaks'));
      await tester.pumpAndSettle();
      expect(bridge.saved.immediatelyStartBreaks, isFalse);
      expect(toggleOn(tester, 'Skip'), isTrue);
    });

    testWidgets('D02 notifications disable immediate start', (tester) async {
      final bridge = await show(
        tester,
        const SettingsScreen(),
        Settings.defaults.copyWith(
          notificationType: NotificationType.notification,
        ),
      );
      // Notification breaks always warn: the switch stays on, drawn like
      // any other, and a tap says why instead of changing it.
      expect(
        tester.widget<BlinkToggle>(toggle('Warn before breaks')).value,
        isTrue,
      );
      await tester.tap(toggle('Warn before breaks'));
      await tester.pumpAndSettle();
      expect(find.text('Locked on'), findsOneWidget);
      // Nothing saved: the tap only explains.
      expect(bridge.calls.where((c) => c == 'save'), isEmpty);
      expect(toggleOn(tester, 'Snooze'), isTrue);
    });

    testWidgets('locked controls explain themselves when tapped', (
      tester,
    ) async {
      await show(tester, const SettingsScreen(), _warned);
      await tester.tap(find.text('Snooze'));
      await tester.pumpAndSettle();
      await tester.tap(toggle('Snooze'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Snooze for'));
      await tester.pumpAndSettle();
      expect(find.text('Snooze is off'), findsOneWidget);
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
      final bridge = await show(tester, const SettingsScreen(), _warned);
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

    testWidgets('D02 Screen time page: Never reset disables the rest', (
      tester,
    ) async {
      final bridge = await show(tester, const SettingsScreen());
      expect(find.text('Rest after 2 min'), findsOneWidget);
      await tester.tap(find.text('Screen time'));
      await tester.pumpAndSettle();
      expect(
        valueCard(tester, 'Away this long counts as a rest').enabled,
        isTrue,
      );
      expect(toggleOn(tester, 'Notify on rest'), isTrue);
      await tester.tap(toggle('Never reset'));
      await tester.pumpAndSettle();
      expect(bridge.saved.idleResetEnabled, isFalse);
      expect(
        valueCard(tester, 'Away this long counts as a rest').enabled,
        isFalse,
      );
      expect(toggleOn(tester, 'Notify on rest'), isFalse);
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
          batteryRestricted: false,
        ),
      );
      await pumpWith(tester, bridge, child: const SettingsScreen());
      await reveal(tester, find.text('1 needed'));
      await tester.tap(find.text('Permissions'));
      await tester.pumpAndSettle();
      expect(find.text('Allowed'), findsNWidgets(2));
      await tester.tap(find.widgetWithText(BlinkChip, 'Allow'));
      expect(bridge.calls, ['openOverlaySettings']);
      expect(find.textContaining('Autostart'), findsOneWidget);
    });

    testWidgets('FR-BG-18 Stop Blink asks first, then stops', (tester) async {
      final bridge = await show(tester, const SettingsScreen());
      await reveal(tester, find.text('Stop Blink'));
      await tester.tap(find.text('Stop Blink'));
      await tester.pumpAndSettle();
      expect(find.text('Stop Blink?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(bridge.calls, isEmpty);
      await tester.tap(find.text('Stop Blink'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();
      expect(bridge.calls, ['quit']);
    });

    testWidgets('Close only closes the screen', (tester) async {
      final popped = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          popped.add(call.method);
          return null;
        },
      );
      final bridge = await show(tester, const SettingsScreen());
      await reveal(tester, find.text('Close'));
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(popped, contains('SystemNavigator.pop'));
      expect(bridge.calls, isEmpty);
    });
  });
}

const _desktopRange = WorkingHoursRange(fromMinutes: 540, toMinutes: 1080);

/// Save in the schedule's confirm bar (not the wheel sheet's).
final Finder _traySave = find.descendant(
  of: find.byType(BlinkConfirmBar),
  matching: find.text('Save'),
);
