import 'package:blink/domain/settings.dart';
import 'package:blink/presentation/settings/settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_bridge.dart';

Finder _switchIn(String cardTitle) => find.descendant(
  of: find.ancestor(of: find.text(cardTitle), matching: find.byType(Card)),
  matching: find.byType(Switch),
);

void main() {
  testWidgets('D04 FR-UI-5 Save appears only for a changed draft and saves', (
    tester,
  ) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge, child: const SettingsScreen());
    expect(find.text('Save'), findsNothing);
    expect(find.text('General'), findsOneWidget);
    expect(find.text('Working Hours'), findsOneWidget);
    expect(find.text('Customization'), findsOneWidget);
    expect(find.text('System'), findsOneWidget);

    await reveal(tester, find.text('Skip'));
    await tester.tap(_switchIn('Skip'));
    await tester.pump();
    expect(find.text('Save'), findsOneWidget);

    // Toggling back makes the draft equal again (deep equality).
    await tester.tap(_switchIn('Skip'));
    await tester.pump();
    expect(find.text('Save'), findsNothing);

    await tester.tap(_switchIn('Skip'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(bridge.calls, ['save']);
    expect(bridge.saved.skipBreakEnabled, isTrue);
    expect(find.text('Settings saved'), findsOneWidget);
    expect(find.text('Save'), findsNothing);
  });

  testWidgets('D03 immediate start disables Snooze and Skip (Study 6.2)', (
    tester,
  ) async {
    final bridge = FakeBridge(
      saved: Settings.defaults.copyWith(immediatelyStartBreaks: true),
    );
    await pumpWith(tester, bridge, child: const SettingsScreen());
    await reveal(tester, find.text('Skip'));
    final snooze = tester.widget<Switch>(_switchIn('Snooze'));
    expect(snooze.value, isFalse);
    expect(snooze.onChanged, isNull);
    expect(tester.widget<Switch>(_switchIn('Skip')).onChanged, isNull);
  });

  testWidgets('time input steppers wrap and mark the draft dirty', (
    tester,
  ) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge, child: const SettingsScreen());
    await tester.tap(find.byTooltip('Decrease h').first);
    await tester.pump();
    expect(find.text('Save'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    // 28 min frequency, hours 0 wraps to 23.
    expect(bridge.saved.breakFrequencySeconds, 23 * 3600 + 28 * 60);
  });

  testWidgets('sound preview uses the draft volume', (tester) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge, child: const SettingsScreen());
    await openTab(tester, 'Customization');
    await reveal(tester, find.byTooltip('Play sound'));
    await tester.tap(find.byTooltip('Play sound'));
    expect(bridge.calls, ['preview GONG 1.0']);
    expect(find.text('Total silence still mutes sounds.'), findsOneWidget);
  });

  testWidgets('D07 working hours: copy a day to others', (tester) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge, child: const SettingsScreen());
    await openTab(tester, 'Working Hours');
    await tester.tap(find.byTooltip('Copy to other days').first);
    await tester.pumpAndSettle();
    expect(find.text('Copy ranges to:'), findsOneWidget);
    final apply = find.widgetWithText(FilledButton, 'Apply');
    expect(tester.widget<FilledButton>(apply).onPressed, isNull);
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Saturday'));
    await tester.pump();
    await tester.tap(apply);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(bridge.saved.hoursFor(Weekday.saturday).enabled, isTrue);
  });

  testWidgets('FR-UI-4 banner for a missing overlay permission', (
    tester,
  ) async {
    final bridge = FakeBridge(
      perms: (
        notificationsRequired: true,
        notifications: true,
        overlay: false,
        batteryExempt: false,
      ),
    );
    await pumpWith(tester, bridge, child: const SettingsScreen());
    expect(
      find.text('Popup breaks need permission to appear over other apps.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Fix').first);
    expect(bridge.calls, ['openOverlaySettings']);
  });

  testWidgets('System tab shows permissions and the manufacturer note', (
    tester,
  ) async {
    final bridge = FakeBridge(
      perms: (
        notificationsRequired: true,
        notifications: true,
        overlay: true,
        batteryExempt: false,
      ),
    );
    await pumpWith(tester, bridge, child: const SettingsScreen());
    await openTab(tester, 'System');
    expect(find.text('Start at boot'), findsOneWidget);
    expect(find.text('Status Text'), findsOneWidget);
    await reveal(tester, find.textContaining('Autostart'));
    expect(find.textContaining('Autostart'), findsOneWidget);
  });

  testWidgets('D07 working hours: enable a day, add and remove ranges', (
    tester,
  ) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge, child: const SettingsScreen());
    await openTab(tester, 'Working Hours');
    // Monday has one range: no remove button (last range stays).
    expect(find.bySemanticsLabel('Remove range'), findsNothing);
    await reveal(tester, find.bySemanticsLabel('Sunday'));
    await tester.tap(find.bySemanticsLabel('Sunday'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(bridge.saved.hoursFor(Weekday.sunday).enabled, isTrue);
    expect(bridge.saved.hoursFor(Weekday.sunday).ranges, [defaultWorkingRange]);

    await reveal(tester, find.text('Add More').first);
    await tester.tap(find.text('Add More').first);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Remove range'), findsWidgets);
    await tester.ensureVisible(find.bySemanticsLabel('Remove range').first);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Remove range').first);
    await tester.pumpAndSettle();
    // Back to the saved ranges: nothing to save.
    expect(find.text('Save'), findsNothing);
    expect(find.bySemanticsLabel('Remove range'), findsNothing);
  });
}
