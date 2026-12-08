import 'package:blink/domain/settings.dart';
import 'package:blink/domain/status.dart';
import 'package:blink/presentation/about/about_screen.dart' show privacyUrl;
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
        batteryRestricted: false,
      ),
    );
    await pumpWith(tester, bridge);
    expect(find.text('Meet Blink'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    // The rhythm: a sample hour drawn with the user's choices.
    expect(find.text('Your break rhythm'), findsOneWidget);
    expect(find.bySemanticsLabel('Step 1 of 3 · Rhythm'), findsOneWidget);
    expect(find.text('1 break'), findsOneWidget);
    await tester.tap(find.text('Scroll'));
    await tester.pumpAndSettle();
    expect(find.text('2 breaks'), findsOneWidget);
    // A longer interval: 25 min of 48 leaves room for one break only.
    var taps = 0;
    while (bridge.saved.breakFrequencySeconds < 25 * 60 && taps++ < 10) {
      await tester.tap(find.bySemanticsLabel('Increase Break every'));
      await tester.pumpAndSettle();
    }
    expect(find.text('1 break'), findsOneWidget);
    while (bridge.saved.breakFrequencySeconds > 20 * 60) {
      await tester.tap(find.bySemanticsLabel('Decrease Break every'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('A few permissions'), findsOneWidget);
    expect(find.bySemanticsLabel('Step 2 of 3 · Permissions'), findsOneWidget);
    expect(find.text('Appear on top'), findsOneWidget);
    expect(find.textContaining('Ultra battery saver'), findsOneWidget);
    // Continue waits for the two needed permissions; Not now is hidden.
    expect(find.text('Not now'), findsNothing);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('A few permissions'), findsOneWidget);
    expect(find.text('Permissions needed'), findsOneWidget);
    expect(find.text('Needed to show breaks'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Allow Notifications'));
    await tester.pumpAndSettle();
    bridge.perms = (
      notificationsRequired: true,
      notifications: true,
      overlay: true,
      batteryExempt: true,
      batteryRestricted: false,
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('You are set'), findsOneWidget);
    expect(find.textContaining('after 20 min on your phone'), findsOneWidget);
    await tester.tap(find.text('Start using Blink'));
    await tester.pumpAndSettle();
    expect(bridge.calls.where((c) => c != 'save'), [
      'requestNotifications',
      'setAppInitialized',
    ]);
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
        breakFrequencySeconds: 20 * 60,
      ),
    );
    await pumpWith(tester, bridge);
    expect(find.textContaining('Next break at'), findsOneWidget);
    expect(find.text('20 min'), findsOneWidget);
    for (final t in ['Breaks', 'Working hours']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    // v5 Home keeps two tiles; Screen time and Sound live in their tabs.
    expect(find.text('Screen time'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Longer interval'));
    await tester.pumpAndSettle();
    expect(bridge.saved.breakFrequencySeconds, 21 * 60);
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

  testWidgets('Home warns when battery use is Restricted', (tester) async {
    final bridge = FakeBridge(
      perms: (
        notificationsRequired: true,
        notifications: true,
        overlay: true,
        batteryExempt: false,
        batteryRestricted: true,
      ),
    );
    await pumpWith(tester, bridge);
    expect(find.text('Allow battery use'), findsOneWidget);
    await tester.tap(find.text('Allow battery use'));
    await tester.pump();
    expect(find.text('Battery is Restricted'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1300));
    expect(bridge.calls, contains('openBatterySettings'));
  });

  testWidgets('FR-UI-4 Home asks for a missing overlay permission', (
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
    await pumpWith(tester, bridge);
    // The fix takes the action's place: no Start break now until allowed.
    expect(find.text('Allow Appear on top'), findsOneWidget);
    expect(find.text('Start break now'), findsNothing);
    await tester.tap(find.text('Allow Appear on top'));
    await tester.pump();
    // It says why first, then opens the setting.
    expect(find.text('Appear on top needed'), findsOneWidget);
    expect(bridge.calls, isEmpty);
    await tester.pump(const Duration(milliseconds: 1300));
    expect(bridge.calls, ['openOverlaySettings']);
    await tester.pumpAndSettle();
  });

  testWidgets('the tab bar switches tabs and keeps each stack', (tester) async {
    await pumpWith(tester, FakeBridge());
    await tester.tap(find.bySemanticsLabel('Schedule'));
    await tester.pumpAndSettle();
    expect(find.text('Break every'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Look'));
    await tester.pumpAndSettle();
    expect(find.text('COLOURS'), findsOneWidget);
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
    await reveal(tester, find.text('Privacy policy'));
    await tester.tap(find.text('Privacy policy'));
    await tester.pump();
    await reveal(tester, find.text('Import settings'));
    await tester.tap(find.text('Import settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings imported'), findsOneWidget);
    await Scrollable.ensureVisible(
      tester.element(find.text('Export settings')),
      alignment: .5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export settings'));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('Share logs')),
      alignment: .5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share logs'));
    bridge.fileResult = null;
    await reveal(tester, find.text('Import settings'));
    await tester.tap(find.text('Import settings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not import that file'), findsOneWidget);
    expect(bridge.calls, [
      'openUrl $privacyUrl',
      'import',
      'export',
      'shareLogs',
      'import',
    ]);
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
    expect(find.text('Meet Blink'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Meet Blink'), findsOneWidget);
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
    expect(find.text('Highlight', skipOffstage: false), findsOneWidget);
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
