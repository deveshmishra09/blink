// Reminder prompts on Home: the battery sheet and the rate card appear only
// when their rules say so (rules: test/domain/prompts_test.dart), and each
// answer is saved and does what it says.
import 'package:blink/domain/prompts.dart';
import 'package:blink/presentation/home/prompts.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, Size;
import 'package:flutter_test/flutter_test.dart';

import 'fake_bridge.dart';

void main() {
  final daysAgo = DateTime.now().subtract(const Duration(days: 8));
  // Seen 8 days ago on 6 days: both prompts' delays have passed.
  final due = PromptState(
    firstSeen: daysAgo,
    lastDayUsed: daysAgo,
    daysUsed: 6,
  );

  FakeBridge bridge({required bool exempt, PromptState? prompts}) => FakeBridge(
    perms: (
      notificationsRequired: true,
      notifications: true,
      overlay: true,
      batteryExempt: exempt,
      batteryRestricted: false,
    ),
  )..prompts = prompts ?? due;

  testWidgets('battery sheet when not exempt; Allow opens the setting', (
    tester,
  ) async {
    final b = bridge(exempt: false);
    await pumpWith(tester, b);
    expect(find.text('Keep breaks coming'), findsOneWidget);
    expect(find.text('Remind me later'), findsOneWidget);
    expect(find.text('Don’t show again'), findsOneWidget);
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(find.text('Keep breaks coming'), findsNothing);
    expect(b.calls, contains('openBatterySettings'));
    expect(b.prompts.battery.snoozedUntil, isNotNull);
    expect(b.prompts.lastShown, isNotNull);
  });

  testWidgets('no battery prompt once exempt: the rate card shows instead', (
    tester,
  ) async {
    final b = bridge(exempt: true);
    await pumpWith(tester, b);
    expect(find.text('Keep breaks coming'), findsNothing);
    expect(find.byType(PromptCard), findsOneWidget);
    await tester.tap(find.text('Rate'));
    await tester.pumpAndSettle();
    expect(find.byType(PromptCard), findsNothing);
    expect(b.calls, contains('openUrl $playUrl'));
    expect(b.prompts.rate.never, isTrue);
  });

  testWidgets("Don't show again is saved and nothing else opens", (
    tester,
  ) async {
    final b = bridge(exempt: false);
    await pumpWith(tester, b);
    await tester.tap(find.text('Don’t show again'));
    await tester.pumpAndSettle();
    expect(b.prompts.battery.never, isTrue);
    expect(b.calls, isNot(contains('openBatterySettings')));
  });

  testWidgets('nothing before the delays, nor within a day of the last', (
    tester,
  ) async {
    final fresh = PromptState(
      firstSeen: DateTime.now(),
      lastDayUsed: DateTime.now(),
      daysUsed: 1,
    );
    await pumpWith(tester, bridge(exempt: false, prompts: fresh));
    expect(find.text('Keep breaks coming'), findsNothing);
    expect(find.byType(PromptCard), findsNothing);
  });

  testWidgets('a prompt shown an hour ago keeps Home quiet', (tester) async {
    final recent = due.copyWith(
      lastShown: DateTime.now().subtract(const Duration(hours: 1)),
    );
    await pumpWith(tester, bridge(exempt: false, prompts: recent));
    expect(find.text('Keep breaks coming'), findsNothing);
  });

  testWidgets('a placed widget ends the widgets prompt for good', (
    tester,
  ) async {
    final b = bridge(exempt: true, prompts: due.copyWith(daysUsed: 1));
    await pumpWith(tester, b); // FakeBridge places NEXT by default
    expect(find.text('Blink on your home screen'), findsNothing);
    expect(b.prompts.widgets.never, isTrue);
  });

  testWidgets('first open after onboarding starts the clock', (tester) async {
    final b = bridge(exempt: false, prompts: const PromptState());
    await pumpWith(tester, b);
    expect(find.text('Keep breaks coming'), findsNothing);
    expect(b.prompts.firstSeen, isNotNull);
    expect(b.prompts.daysUsed, 1);
  });

  testWidgets('landscape shows rate as the sheet: no room on Home', (
    tester,
  ) async {
    final b = bridge(exempt: true);
    await pumpWith(tester, b, size: const Size(2400, 1080));
    expect(find.byType(PromptCard), findsNothing);
    expect(find.text('Enjoying Blink?'), findsOneWidget);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(b.prompts.rate.snoozedUntil, isNotNull);
  });

  testWidgets('widgets card when none is placed; Choose opens the sheet', (
    tester,
  ) async {
    final b = bridge(exempt: true)..placed = [];
    await pumpWith(tester, b);
    expect(find.text('Blink on your home screen'), findsOneWidget);
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    expect(find.text('Add a widget'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Add Quiet, 2×2'));
    await tester.pumpAndSettle();
    expect(b.calls, contains('pinWidget QUIET'));
    expect(find.text('Add a widget'), findsNothing);
    // The launcher's dialog closes: Blink resumes and confirms.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Widget added'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a launcher that cannot add widgets gets the manual steps', (
    tester,
  ) async {
    final b = bridge(exempt: true)
      ..placed = []
      ..canPin = false;
    await pumpWith(tester, b);
    // No widgets prompt without pinning: rate is next.
    expect(find.text('Blink on your home screen'), findsNothing);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Home screen widgets'));
    await tester.tap(find.text('Home screen widgets'));
    await tester.pump();
    expect(find.text('Add it from your home screen'), findsOneWidget);
    expect(b.calls.where((c) => c.startsWith('pinWidget')), isEmpty);
  });
}
