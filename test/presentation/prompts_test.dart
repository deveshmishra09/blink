// Reminder prompts on Home: the battery sheet and the rate card appear only
// when their rules say so (rules: test/domain/prompts_test.dart), and each
// answer is saved and does what it says.
import 'package:blink/domain/prompts.dart';
import 'package:blink/presentation/home/prompts.dart';
import 'package:flutter/widgets.dart' show Size;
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
}
