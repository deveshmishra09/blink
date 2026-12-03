import 'package:blink/domain/status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_bridge.dart';

void main() {
  testWidgets('D08 FR-UI-1 onboarding walks the needed steps then finishes', (
    tester,
  ) async {
    final bridge = FakeBridge(
      initialized: false,
      perms: (
        notificationsRequired: true,
        notifications: false,
        overlay: false,
        batteryExempt: true,
      ),
    );
    await pumpWith(tester, bridge);
    expect(find.text('Blink runs in the background'), findsOneWidget);
    await tester.tap(find.text("Understood, let's go!"));
    await tester.pumpAndSettle();
    expect(find.text('Allow notifications'), findsOneWidget);
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(find.text('Allow Blink to appear over other apps'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(bridge.calls, ['requestNotifications', 'setAppInitialized']);
    expect(find.text('Next break in 25 minutes'), findsOneWidget);
  });

  testWidgets('F06 FR-UI-10 Home disable sheet and live status', (
    tester,
  ) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge);
    await tester.tap(find.text('Disable...'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 hour'));
    await tester.pumpAndSettle();
    expect(bridge.calls, ['disable 60']);

    bridge.statuses.add(
      const Status(
        lines: ['Disabled for 59m'],
        headline: 'Disabled for 59m',
        compactText: null,
        breaksEnabled: false,
        havingBreak: false,
        canStartBreakNow: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Disabled for 59m'), findsOneWidget);
    await tester.tap(find.text('Enable'));
    expect(bridge.calls.last, 'enable');
  });

  testWidgets('FR-BG-18 Quit asks first', (tester) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quit'));
    await tester.pumpAndSettle();
    expect(find.text('Quit Blink?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(bridge.calls, isEmpty);
  });

  testWidgets('About shows the build and attribution', (tester) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('Build: 1.0.0 (1)'), findsOneWidget);
    expect(find.textContaining('Based on BreakTimer by Tom Watson'), findsOne);
  });

  testWidgets('a notification Settings tap opens Settings', (tester) async {
    final bridge = FakeBridge(route: 'settings');
    await pumpWith(tester, bridge);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('a break in progress is shown once, without Start', (
    tester,
  ) async {
    final bridge = FakeBridge(
      currentStatus: const Status(
        lines: [],
        headline: 'Break in progress',
        compactText: null,
        breaksEnabled: true,
        havingBreak: true,
        canStartBreakNow: false,
      ),
    );
    await pumpWith(tester, bridge);
    expect(find.text('Break in progress'), findsOneWidget);
    expect(find.text('Start break now'), findsNothing);
  });

  testWidgets('F07 FR-SET-9 About imports, exports and shares logs', (
    tester,
  ) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings imported'), findsOneWidget);
    await tester.tap(find.text('Export settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share logs'));
    bridge.fileResult = null;
    await tester.tap(find.text('Import settings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not import that file'), findsOneWidget);
    expect(bridge.calls, ['import', 'export', 'shareLogs', 'import']);
  });

  testWidgets('F06 every Disable duration reaches the engine', (tester) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge);
    for (final label in [
      'Indefinitely',
      '30 minutes',
      '1 hour',
      '2 hours',
      '4 hours',
      'Rest of day',
    ]) {
      await tester.tap(find.text('Disable...'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(bridge.calls, [
      'disable null',
      'disable 30',
      'disable 60',
      'disable 120',
      'disable 240',
      'restOfDay',
    ]);
  });

  testWidgets('D08 Back does not dismiss onboarding', (tester) async {
    final bridge = FakeBridge(initialized: false);
    await pumpWith(tester, bridge);
    expect(find.text('Blink runs in the background'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Blink runs in the background'), findsOneWidget);
    expect(bridge.calls, isNot(contains('setAppInitialized')));
  });
}
