import 'package:blink/domain/settings.dart';
import 'package:blink/domain/status.dart';
import 'package:blink/presentation/widgets/blink.dart';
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
    expect(find.text('Breaks that fit your day'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Allow notifications'), findsOneWidget);
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(find.text('Appear over other apps'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('You are set'), findsOneWidget);
    expect(find.textContaining('Ultra battery saver'), findsOneWidget);
    await tester.tap(find.text('Start using Blink'));
    await tester.pumpAndSettle();
    expect(bridge.calls, ['requestNotifications', 'setAppInitialized']);
    expect(find.text('Next break in 25 minutes'), findsOneWidget);
  });

  testWidgets('F06 FR-UI-10 Home disable sheet and live status', (
    tester,
  ) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge);
    await tester.tap(find.bySemanticsLabel('Disable breaks'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('1 hour'));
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
    expect(find.text('Breaks disabled'), findsOneWidget);
    expect(find.text('Off'), findsWidgets);
    await tester.tap(find.text('Enable'));
    expect(bridge.calls.last, 'enable');
  });

  testWidgets('About shows the build and attribution', (tester) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge);
    await openAbout(tester);
    expect(find.text('Build: 1.0.0 (1)'), findsOneWidget);
    expect(find.textContaining('Based on BreakTimer by Tom Watson'), findsOne);
  });

  testWidgets('a notification Settings tap opens Settings', (tester) async {
    final bridge = FakeBridge(route: 'settings');
    await pumpWith(tester, bridge);
    expect(find.text('Highlight'), findsOneWidget);
  });

  testWidgets('A5 Home: the counting dial, interval steps and cards', (
    tester,
  ) async {
    final now = DateTime.now();
    final bridge = FakeBridge(
      currentStatus: Status(
        lines: const ['Next break in 13 minutes'],
        headline: 'Next break in 13 minutes',
        compactText: null,
        breaksEnabled: true,
        havingBreak: false,
        canStartBreakNow: true,
        nextBreakAt: now.add(const Duration(minutes: 13, seconds: 30)),
        breakFrequencySeconds: 28 * 60,
      ),
    );
    await pumpWith(tester, bridge);
    expect(find.textContaining('Next break at'), findsOneWidget);
    expect(find.text('28 min'), findsOneWidget);
    for (final t in ['Breaks', 'Working hours', 'Smart breaks', 'Sound']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await tester.tap(find.bySemanticsLabel('Longer interval'));
    await tester.pumpAndSettle();
    expect(bridge.saved.breakFrequencySeconds, 29 * 60);
    await tester.tap(find.text('Start break now'));
    expect(bridge.calls.last, 'startBreakNow');
    await tester.tap(find.bySemanticsLabel('Mute break sound'));
    await tester.pumpAndSettle();
    expect(bridge.saved.soundType, SoundType.none);
  });

  testWidgets('Home: outside working hours keeps a quiet Start', (
    tester,
  ) async {
    final now = DateTime.now();
    final bridge = FakeBridge(
      currentStatus: Status(
        lines: const ['Outside of working hours'],
        headline: 'Outside of working hours',
        compactText: null,
        breaksEnabled: true,
        havingBreak: false,
        canStartBreakNow: true,
        outsideWorkingHours: true,
        resumesAt: DateTime(now.year, now.month, now.day + 1, 9),
      ),
    );
    await pumpWith(tester, bridge);
    expect(find.text('Outside working hours'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('breaks resume tomorrow')), findsOne);
    expect(
      tester.widget<BlinkActionPill>(find.byType(BlinkActionPill)).quiet,
      isTrue,
    );
  });

  testWidgets('FR-UI-4 Home notes a missing overlay permission', (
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
    await pumpWith(tester, bridge);
    expect(
      find.text('Popup breaks need permission to appear over other apps.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Fix'));
    expect(bridge.calls, ['openOverlaySettings']);
  });

  testWidgets('the tab bar switches tabs and keeps each stack', (tester) async {
    await pumpWith(tester, FakeBridge());
    await tester.tap(find.bySemanticsLabel('Schedule'));
    await tester.pumpAndSettle();
    expect(find.text('Break every'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Look'));
    await tester.pumpAndSettle();
    expect(find.text('Colours'), findsOneWidget);
    await openAbout(tester);
    await tester.tap(find.bySemanticsLabel('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Build: 1.0.0 (1)'), findsOneWidget);
    // Re-tapping the active tab returns to its root; Back pops first.
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Highlight', skipOffstage: false), findsOneWidget);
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
    await openAbout(tester);
    await tester.tap(find.text('Import settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings imported'), findsOneWidget);
    await tester.tap(find.text('Export settings'));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('Share logs')),
      alignment: .5,
    );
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
      'Indefinitely until you enable',
      '30 minutes',
      '1 hour',
      '2 hours',
      '4 hours',
      'Rest of day until midnight',
    ]) {
      await tester.tap(find.bySemanticsLabel('Disable breaks'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(label));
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
    expect(find.text('Breaks that fit your day'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Breaks that fit your day'), findsOneWidget);
    expect(bridge.calls, isNot(contains('setAppInitialized')));
  });
  testWidgets('landscape: the tab bar stands as a rail, Home in two panes', (
    tester,
  ) async {
    final bridge = FakeBridge();
    await pumpWith(tester, bridge);
    tester.view.physicalSize = const Size(2400, 1080);
    await tester.pumpAndSettle();
    final bar = tester.widget<BlinkTabBar>(find.byType(BlinkTabBar));
    expect(bar.vertical, isTrue);
    expect(find.text('Start break now'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    expect(find.text('Highlight'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> openAbout(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Settings'));
  await tester.pumpAndSettle();
  await reveal(tester, find.text('About Blink'));
  await tester.tap(find.text('About Blink'));
  await tester.pumpAndSettle();
}
